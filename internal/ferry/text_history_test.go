package ferry

import (
	"encoding/json"
	"errors"
	"net/http"
	"path/filepath"
	"reflect"
	"strings"
	"testing"
)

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
}
