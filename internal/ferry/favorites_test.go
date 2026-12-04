package ferry

import (
	"fmt"
	"net/http"
	"slices"
	"strings"
	"testing"
)

func TestFavoritesAreSharedVersionedAndSurviveRestart(t *testing.T) {
	ctx := t.Context()
	dir := t.TempDir()
	store, err := OpenStore(ctx, dir)
	if err != nil {
		t.Fatal(err)
	}
	defer func() { _ = store.Close() }()
	h := NewHandler(store, HandlerOptions{})
	a, b := joinEditDevice(t, h, "Computer"), joinEditDevice(t, h, "Android")
	text, err := store.CreateTextForDevice(ctx, a.Device, "Original retained")
	if err != nil {
		t.Fatal(err)
	}
	file, err := store.CreateFileForDevice(ctx, b.Device, "Keep.txt", "text/plain", strings.NewReader("kept bytes"))
	if err != nil {
		t.Fatal(err)
	}
	put := func(token, id string, value bool) favoriteChange {
		t.Helper()
		r := authenticatedRequest(t, h, "PUT", "/api/v1/messages/"+id+"/favorite", fmt.Sprintf(`{"favorite":%t}`, value), token)
		assertStatus(t, r, 200)
		var c favoriteChange
		decodeResponse(t, r, &c)
		if c.ID != id || c.Favorite != value {
			t.Fatalf("wrong acknowledgement: %+v", c)
		}
		return c
	}
	page := func(token string, after int64, limit int, want ...favoriteChange) int64 {
		t.Helper()
		r := authenticatedRequest(t, h, "GET", fmt.Sprintf("/api/v1/messages?after=10000&after_favorite=%d&limit=%d", after, limit), "", token)
		assertStatus(t, r, 200)
		var p struct {
			Messages  []Message        `json:"messages"`
			Favorites []favoriteChange `json:"favorite_changes"`
			Next      int64            `json:"next_favorite_cursor"`
		}
		decodeResponse(t, r, &p)
		if p.Favorites == nil || len(p.Messages) != 0 || !slices.Equal(p.Favorites, want) {
			t.Fatalf("unexpected delta: %+v", p)
		}
		expected := after
		if len(want) > 0 {
			expected = want[len(want)-1].Sequence
		}
		if p.Next != expected {
			t.Fatal("wrong independent cursor")
		}
		return p.Next
	}
	unmarked := getExport(t, h, a.Token, "")
	if c := put(a.Token, text.ID, false); c.Sequence != 0 {
		t.Fatal("never-starred unstar created a change")
	}
	if unmarked.Revision != getExport(t, h, b.Token, "").Revision {
		t.Fatal("no-op disturbed export")
	}
	first := put(b.Token, text.ID, true)
	if first.Sequence <= 0 {
		t.Fatal("missing version")
	}
	marked := getExport(t, h, a.Token, "")
	if marked.Revision == unmarked.Revision || !strings.Contains(marked.Items[0].Entry, " [★]\nOriginal retained") {
		t.Fatal("star absent from transcript")
	}
	assertExportChanged(t, h, a.Token, unmarked)
	if put(a.Token, text.ID, true) != first || marked.Revision != getExport(t, h, b.Token, "").Revision {
		t.Fatal("replay not idempotent")
	}
	second := put(a.Token, file.ID, true)
	if second.Sequence <= first.Sequence {
		t.Fatal("unsorted versions")
	}
	next := page(a.Token, 0, 1, first)
	page(b.Token, next, 1, second)
	third := put(a.Token, text.ID, false)
	if third.Sequence <= second.Sequence {
		t.Fatal("unstar did not advance")
	}
	page(b.Token, next, 20, second, third)
	page(a.Token, third.Sequence, 20)
	if err := store.Close(); err != nil {
		t.Fatal(err)
	}
	store, err = OpenStore(ctx, dir)
	if err != nil {
		t.Fatal(err)
	}
	h = NewHandler(store, HandlerOptions{})
	page(a.Token, 0, 10, second, third)
	res := getExport(t, h, b.Token, "")
	if len(res.Items) != 2 || strings.Contains(res.Items[0].Entry, "[★]") || !strings.Contains(res.Items[1].Entry, "[★]") {
		t.Fatal("lost original, file star or unstar")
	}
	if c := put(b.Token, file.ID, false); c.Sequence <= third.Sequence {
		t.Fatal("file unstar")
	}
	r := authenticatedRequest(t, h, "GET", file.File.DownloadURL, "", b.Token)
	assertStatus(t, r, 200)
	if r.Body.String() != "kept bytes" {
		t.Fatal("unstar changed file bytes")
	}
	assertStatus(t, authenticatedRequest(t, h, "DELETE", "/api/v1/messages/"+text.ID, "", b.Token), 200)
	assertStatus(t, authenticatedRequest(t, h, "PUT", "/api/v1/messages/"+text.ID+"/favorite", `{"favorite":true}`, a.Token), 404)
	var n int
	if err := store.db.QueryRow(`SELECT count(*) FROM message_favorites WHERE message_id=?`, text.ID).Scan(&n); err != nil || n != 0 {
		t.Fatal("dangling state after recall", err)
	}
}

func TestFavoriteContractAndAuthorization(t *testing.T) {
	h, s := newRawTestApp(t, false)
	a := joinEditDevice(t, h, "author")
	peer := joinEditDevice(t, h, "peer")
	m, err := s.CreateText(t.Context(), "legacy", "test")
	if err != nil {
		t.Fatal(err)
	}
	path := "/api/v1/messages/" + m.ID + "/favorite"
	for _, body := range []string{`{}`, `null`, `{"favorite":null}`, `{"favorite":1}`, `{"favorite":true,"extra":true}`, `{"favorite":false,"favorite":true}`, `{"favorite":true} {}`} {
		assertStatus(t, authenticatedRequest(t, h, "PUT", path, body, a.Token), 400)
	}
	assertStatus(t, authenticatedRequest(t, h, "PUT", path, `{"favorite":true}`, ""), 401)
	assertStatus(t, authenticatedRequest(t, h, "DELETE", "/api/v1/devices/"+peer.Device.ID, "", a.Token), 204)
	assertStatus(t, authenticatedRequest(t, h, "PUT", path, `{"favorite":true}`, peer.Token), 401)
	for _, q := range []string{"after_favorite=", "after_favorite=-1", "after_favorite=x", "after_favorite=1&after_favorite=2"} {
		assertStatus(t, authenticatedRequest(t, h, "GET", "/api/v1/messages?"+q, "", a.Token), 400)
	}
	r := authenticatedRequest(t, h, http.MethodGet, "/api/v1/messages", "", a.Token)
	assertStatus(t, r, 200)
	if strings.Contains(r.Body.String(), "favorite") {
		t.Fatal("legacy wire shape changed")
	}
}

func TestFavoritesSynchronizeAndRemainIdempotent(t *testing.T) {
	h, store := newRawTestApp(t, false)
	one, two := joinEditDevice(t, h, "One"), joinEditDevice(t, h, "Two")
	m, err := store.CreateTextForDevice(t.Context(), one.Device, "keep this")
	if err != nil {
		t.Fatal(err)
	}
	set := func(token string, value bool) favoriteChange {
		t.Helper()
		r := authenticatedRequest(t, h, http.MethodPut, "/api/v1/messages/"+m.ID+"/favorite", fmt.Sprintf(`{"favorite":%t}`, value), token)
		assertStatus(t, r, 200)
		var c favoriteChange
		decodeResponse(t, r, &c)
		return c
	}
	zero := set(one.Token, false)
	if zero.Sequence != 0 || zero.Favorite {
		t.Fatal(zero)
	}
	star := set(one.Token, true)
	if !star.Favorite || star.Sequence <= 0 || set(two.Token, true) != star {
		t.Fatal("star replay allocated a new version")
	}
	r := authenticatedRequest(t, h, http.MethodGet, "/api/v1/messages?after_favorite=0&after_edit=0", "", two.Token)
	assertStatus(t, r, 200)
	var page struct {
		Changes []favoriteChange `json:"favorite_changes"`
		Next    int64            `json:"next_favorite_cursor"`
	}
	decodeResponse(t, r, &page)
	if len(page.Changes) != 1 || page.Changes[0] != star || page.Next != star.Sequence {
		t.Fatalf("sync %#v", page)
	}
	r = authenticatedRequest(t, h, http.MethodGet, "/api/v1/favorites", "", two.Token)
	var favorites messagePage
	decodeResponse(t, r, &favorites)
	if len(favorites.Messages) != 1 || favorites.Messages[0].ID != m.ID {
		t.Fatalf("favorites %#v", favorites)
	}
	unstar := set(two.Token, false)
	if unstar.Favorite || unstar.Sequence <= star.Sequence || set(one.Token, false) != unstar {
		t.Fatal("unstar replay changed state")
	}
	set(one.Token, true)
	assertStatus(t, authenticatedRequest(t, h, http.MethodDelete, "/api/v1/messages/"+m.ID, "", one.Token), 200)
	assertStatus(t, authenticatedRequest(t, h, http.MethodPut, "/api/v1/messages/"+m.ID+"/favorite", `{"favorite":true}`, one.Token), 404)
	r = authenticatedRequest(t, h, http.MethodGet, "/api/v1/favorites", "", two.Token)
	decodeResponse(t, r, &favorites)
	if len(favorites.Messages) != 0 {
		t.Fatal("deleted favorite survived")
	}
}

func TestFavoriteValidationAndSparsePages(t *testing.T) {
	h, store := newRawTestApp(t, false)
	d := joinEditDevice(t, h, "Reader")
	var starred []Message
	for i := 0; i < 6; i++ {
		m, err := store.CreateTextForDevice(t.Context(), d.Device, fmt.Sprint(i))
		if err != nil {
			t.Fatal(err)
		}
		if i%2 == 0 {
			starred = append(starred, m)
			if _, err = store.setFavorite(t.Context(), d.Device.ID, m.ID, true); err != nil {
				t.Fatal(err)
			}
		}
	}
	endpoint := "/api/v1/messages/" + starred[0].ID + "/favorite"
	for _, body := range []string{`{}`, `{"favorite":null}`, `{"favorite":1}`, `{"favorite":true,"extra":1}`, `{"favorite":true,"favorite":false}`} {
		assertStatus(t, authenticatedRequest(t, h, http.MethodPut, endpoint, body, d.Token), 400)
	}
	for _, q := range []string{"after_favorite=-1", "after_favorite=", "after_favorite=0&after_favorite=1"} {
		assertStatus(t, authenticatedRequest(t, h, http.MethodGet, "/api/v1/messages?"+q, "", d.Token), 400)
	}
	first, err := readMessagePage(t.Context(), store.db, 0, 2, true, "")
	if err != nil {
		t.Fatal(err)
	}
	if !first.HasMore || len(first.Messages) != 2 || first.NextBefore != starred[1].Sequence {
		t.Fatalf("first %#v", first)
	}
	last, err := readMessagePage(t.Context(), store.db, first.NextBefore, 2, true, "")
	if err != nil {
		t.Fatal(err)
	}
	if last.HasMore || len(last.Messages) != 1 || last.Messages[0].ID != starred[0].ID {
		t.Fatalf("last %#v", last)
	}
}
