package ferry

import (
	"net/http"
	"testing"
)

func TestEditorDisplayNameIsResolvedWhenRead(t *testing.T) {
	h, store := newRawTestApp(t, false)
	author, editor := joinEditDevice(t, h, "Author Mac"), joinEditDevice(t, h, "Editor Phone")
	original, err := store.CreateTextForDevice(t.Context(), author.Device, "original")
	if err != nil {
		t.Fatal(err)
	}
	if edited := putEdit(t, h, editor, original, "fixed", 0); edited.EditedByDisplayName != "" {
		t.Fatalf("unexpected editor name: %#v", edited)
	}
	if err := store.setDeviceName(t.Context(), editor.Device.ID, "Max"); err != nil {
		t.Fatal(err)
	}
	r := authenticatedRequest(t, h, http.MethodGet, "/api/v1/messages?after=0&after_edit=0&after_retraction=0", "", author.Token)
	assertStatus(t, r, 200)
	var page editPage
	decodeResponse(t, r, &page)
	if len(page.Edits) != 1 || page.Edits[0].EditedBy != "Editor Phone" || page.Edits[0].EditedByDisplayName != "Max" {
		t.Fatalf("editor names: %#v", page.Edits)
	}
}
