package ferry

import (
	"encoding/json"
	"errors"
	"fmt"
	"net/http"
	"path/filepath"
	"reflect"
	"strings"
	"testing"
)

func readTextHistory(t *testing.T, h http.Handler, token, path string) textHistoryPage {
	t.Helper()
	w := authenticatedRequest(t, h, http.MethodGet, path, "", token)
	assertStatus(t, w, http.StatusOK)
	if w.Header().Get("Cache-Control") != "no-store" {
		t.Fatal("text history must not be cached")
	}
	var page textHistoryPage
	decodeResponse(t, w, &page)
	return page
}

func saveTextWithDismissals(t *testing.T, h http.Handler, device claimResponse, base string, message Message, text string, urls []string) Message {
	t.Helper()
	body, err := json.Marshal(map[string]any{
		"text": text, "expected_edit_sequence": message.EditSequence, "dismissed_previews": urls,
	})
	if err != nil {
		t.Fatal(err)
	}
	w := authenticatedRequest(t, h, http.MethodPut, base+"/messages/"+message.ID+"/text", string(body), device.Token)
	assertStatus(t, w, http.StatusOK)
	var result Message
	decodeResponse(t, w, &result)
	return result
}

func TestTextHistorySnapshotsPaginationAndRestore(t *testing.T) {
	h, store := newRawTestApp(t, false)
	author, editor := joinTestDevice(t, h, "Author"), joinTestDevice(t, h, "Editor")
	original, err := store.CreateTextForDevice(t.Context(), author.Device, "original")
	if err != nil {
		t.Fatal(err)
	}
	path := "/api/v1/messages/" + original.ID + "/text-history"
	assertStatus(t, authenticatedRequest(t, h, http.MethodGet, path, "", ""), http.StatusUnauthorized)
	page := readTextHistory(t, h, editor.Token, path)
	if len(page.Revisions) != 1 || page.Revisions[0].EditSequence != 0 ||
		page.Revisions[0].Text != "original" || page.Revisions[0].EditedAt != original.CreatedAt ||
		page.Revisions[0].EditedBy != author.Device.Name || page.HasMore {
		t.Fatalf("original history: %+v", page)
	}
	first := putEdit(t, h, editor, original, "first edit", 0)
	second := putEdit(t, h, author, original, "second edit", first.EditSequence)
	page = readTextHistory(t, h, editor.Token, path+"?limit=2")
	if page.MessageID != original.ID || page.CurrentEditSequence != second.EditSequence || !page.HasMore ||
		page.NextBefore != first.EditSequence || len(page.Revisions) != 2 ||
		page.Revisions[0].Text != "second edit" || page.Revisions[1].Text != "first edit" ||
		page.Revisions[0].EditedAt == "" || page.Revisions[1].EditedBy != editor.Device.Name {
		t.Fatalf("first history page: %+v", page)
	}
	older := readTextHistory(t, h, editor.Token, fmt.Sprintf("%s?before=%d&limit=2", path, page.NextBefore))
	if len(older.Revisions) != 1 || older.Revisions[0].Text != "original" ||
		older.Revisions[0].EditSequence != 0 || older.HasMore || older.NextBefore != 0 {
		t.Fatalf("older history page: %+v", older)
	}
	// Reading/selecting history never writes. Restoring is an ordinary Save
	// against the current message, retaining every intervening revision.
	putEdit(t, h, editor, original, older.Revisions[0].Text, second.EditSequence)
	page = readTextHistory(t, h, editor.Token, path)
	if len(page.Revisions) != 4 || page.Revisions[0].Text != "original" || page.Revisions[1].Text != "second edit" {
		t.Fatalf("restoration lost history: %+v", page)
	}
	if err := store.setDeviceName(t.Context(), editor.Device.ID, "Shared editor"); err != nil {
		t.Fatal(err)
	}
	page = readTextHistory(t, h, author.Token, path)
	if page.Revisions[0].EditedByDisplayName != "Shared editor" || page.Revisions[2].EditedByDisplayName != "Shared editor" {
		t.Fatalf("historical editor profile: %+v", page)
	}
	for _, query := range []string{"?before=-1", "?limit=0", "?limit=101", "?before=1&before=2", "?other=1"} {
		assertStatus(t, authenticatedRequest(t, h, http.MethodGet, path+query, "", editor.Token), http.StatusBadRequest)
	}
	for _, header := range []string{"X-Ferry-Text-History", "X-Ferry-Preview-Dismissal"} {
		w := authenticatedRequest(t, h, http.MethodGet, "/api/v1/session", "", editor.Token)
		if w.Header().Get(header) != "1" {
			t.Fatalf("missing capability %s", header)
		}
	}
}

func TestDismissedPreviewsPersistAndCannotReturn(t *testing.T) {
	h, store := newRawTestApp(t, false)
	device := joinTestDevice(t, h, "Editor")
	const firstURL, secondURL = "https://example.com/first", "https://example.com/second"
	text := "(" + firstURL + ") " + secondURL
	original, err := store.CreateTextForDevice(t.Context(), device.Device, text)
	if err != nil {
		t.Fatal(err)
	}
	updated := saveTextWithDismissals(t, h, device, "/api/v1", original, text, []string{firstURL, firstURL})
	if !reflect.DeepEqual(updated.DismissedPreviews, []string{firstURL}) || updated.EditSequence <= 0 {
		t.Fatalf("dismissal result: %+v", updated)
	}
	if err := store.checkPreviewLink(t.Context(), device.Device.ID, original.ID, firstURL); !errors.Is(err, ErrNotFound) {
		t.Fatalf("dismissed link can still be fetched: %v", err)
	}
	if err := store.checkPreviewLink(t.Context(), device.Device.ID, original.ID, secondURL); err != nil {
		t.Fatalf("other preview disappeared: %v", err)
	}
	// An older client omits the new field. Removing/reinserting the URL and
	// restoring old text must never resurrect its dismissed card.
	without := putEdit(t, h, device, original, "no links", updated.EditSequence)
	restored := putEdit(t, h, device, original, text, without.EditSequence)
	if !reflect.DeepEqual(restored.DismissedPreviews, []string{firstURL}) {
		t.Fatalf("ordinary edit discarded dismissals: %+v", restored)
	}
	restored = saveTextWithDismissals(t, h, device, "/api/v1", restored, text, []string{})
	if !reflect.DeepEqual(restored.DismissedPreviews, []string{firstURL}) {
		t.Fatal("empty dismissal list resurrected a preview")
	}
	modern := authenticatedRequest(t, h, http.MethodGet, "/api/v1/messages?after_edit=0", "", device.Token)
	assertStatus(t, modern, http.StatusOK)
	assertBodyContains(t, modern, `"dismissed_previews":["https://example.com/first"]`)
	legacy := authenticatedRequest(t, h, http.MethodGet, "/api/v1/messages", "", device.Token)
	if strings.Contains(legacy.Body.String(), "dismissed_previews") {
		t.Fatal("new field leaked into the closed legacy feed")
	}
	dir := filepath.Dir(store.blobsDir)
	if err := store.Close(); err != nil {
		t.Fatal(err)
	}
	reopened, err := OpenStore(t.Context(), dir)
	if err != nil {
		t.Fatal(err)
	}
	defer reopened.Close()
	messages, _, err := reopened.ListMessages(t.Context(), 0, 10)
	if err != nil || len(messages) != 1 || !reflect.DeepEqual(messages[0].DismissedPreviews, []string{firstURL}) {
		t.Fatalf("restart lost dismissals: %+v %v", messages, err)
	}
	history, err := reopened.textHistory(t.Context(), original.ID, 0, 100)
	if err != nil || len(history.Revisions) != 5 {
		t.Fatalf("restart lost text history: %+v %v", history, err)
	}
}

func TestTextHistoryAndDismissalsAreAtomicAndScoped(t *testing.T) {
	h, store := newRawTestApp(t, false)
	device := joinTestDevice(t, h, "Editor")
	room := catalogCreate(t, h, device.Token, "Notes")
	base := catalogPath + "/" + room.ID
	ctx := withTimeline(t.Context(), room.ID)
	const link = "https://example.com/page"
	original, err := store.CreateTextForDevice(ctx, device.Device, link)
	if err != nil {
		t.Fatal(err)
	}
	updated := saveTextWithDismissals(t, h, device, base, original, link, []string{link})
	foreign := "/api/v1/messages/" + original.ID
	assertStatus(t, authenticatedRequest(t, h, http.MethodGet, foreign+"/text-history", "", device.Token), http.StatusNotFound)
	assertStatus(t, authenticatedRequest(t, h, http.MethodPut, foreign+"/text",
		`{"text":"wrong room","expected_edit_sequence":0,"dismissed_previews":[]}`, device.Token), http.StatusNotFound)
	path := base + "/messages/" + original.ID
	stale := fmt.Sprintf(`{"text":"stale","expected_edit_sequence":0,"dismissed_previews":[%q]}`, link)
	assertStatus(t, authenticatedRequest(t, h, http.MethodPut, path+"/text", stale, device.Token), http.StatusConflict)
	for _, value := range []string{"null", `"url"`, "true", "[null]", `["javascript:alert(1)"]`,
		`["https://example.com/not-in-message"]`, `["https://example.com/\ud800"]`} {
		body := fmt.Sprintf(`{"text":"changed","expected_edit_sequence":%d,"dismissed_previews":%s}`, updated.EditSequence, value)
		assertStatus(t, authenticatedRequest(t, h, http.MethodPut, path+"/text", body, device.Token), http.StatusBadRequest)
	}
	page := readTextHistory(t, h, device.Token, path+"/text-history")
	if len(page.Revisions) != 2 || page.CurrentEditSequence != updated.EditSequence || page.Revisions[0].Text != link {
		t.Fatalf("failed edit changed history: %+v", page)
	}
	if _, err := store.db.Exec(`CREATE TRIGGER fail_text_history BEFORE INSERT ON message_text_history
		WHEN NEW.edit_sequence>0 BEGIN SELECT RAISE(ABORT, 'cannot preserve history'); END`); err != nil {
		t.Fatal(err)
	}
	if _, err := store.editTextWithPreviews(ctx, device.Device.ID, original.ID, link+" https://example.com/new", updated.EditSequence,
		[]string{"https://example.com/new"}); err == nil {
		t.Fatal("injected failure should reject the edit")
	}
	m, err := store.messageByID(ctx, original.ID)
	if err != nil || m.EditSequence != updated.EditSequence || *m.Text != link || !reflect.DeepEqual(m.DismissedPreviews, []string{link}) {
		t.Fatalf("partial text/dismissal save: %+v %v", m, err)
	}
	if _, err := store.db.Exec(`DROP TRIGGER fail_text_history`); err != nil {
		t.Fatal(err)
	}
	// A durable recall intent hides the history before physical cleanup.
	if _, err := store.db.Exec(`INSERT INTO retractions(message_id,timeline_id) VALUES (?,?)`, original.ID, room.ID); err != nil {
		t.Fatal(err)
	}
	assertStatus(t, authenticatedRequest(t, h, http.MethodGet, path+"/text-history", "", device.Token), http.StatusNotFound)
	if err := store.RetractMessage(ctx, device.Device.ID, original.ID); err != nil {
		t.Fatal(err)
	}
	catalogDBCount(t, store, 0, `SELECT COUNT(*) FROM message_text_history WHERE message_id=?`, original.ID)
	catalogDBCount(t, store, 0, `SELECT COUNT(*) FROM message_dismissed_previews WHERE message_id=?`, original.ID)
}

func TestTextHistoryUpgradeKeepsKnownBaselineOnly(t *testing.T) {
	h, store := newRawTestApp(t, false)
	device := joinTestDevice(t, h, "Editor")
	message, err := store.CreateTextForDevice(t.Context(), device.Device, "discarded before upgrade")
	if err != nil {
		t.Fatal(err)
	}
	prior := putEdit(t, h, device, message, "known at upgrade", 0)
	// Simulate an older database: no historical text existed, only the most
	// recent edit metadata. Reopening installs the additive tables.
	if _, err := store.db.Exec(`DROP TABLE message_text_history; DROP TABLE message_dismissed_previews`); err != nil {
		t.Fatal(err)
	}
	dir := filepath.Dir(store.blobsDir)
	if err := store.Close(); err != nil {
		t.Fatal(err)
	}
	upgraded, err := OpenStore(t.Context(), dir)
	if err != nil {
		t.Fatal(err)
	}
	defer upgraded.Close()
	if _, err := upgraded.EditText(t.Context(), device.Device.ID, message.ID, "after upgrade", prior.EditSequence); err != nil {
		t.Fatal(err)
	}
	history, err := upgraded.textHistory(t.Context(), message.ID, 0, 100)
	if err != nil || len(history.Revisions) != 2 || history.Revisions[1].Text != "known at upgrade" ||
		history.Revisions[1].EditSequence != prior.EditSequence || history.Revisions[1].EditedAt != "" {
		t.Fatalf("invented history or timestamp: %+v %v", history, err)
	}
}
