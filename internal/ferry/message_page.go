package ferry

import (
	"errors"
	"net/http"
	"net/url"
)

func pageQuery(values url.Values) (int64, int, error) {
	for key, v := range values {
		if (key != "before" && key != "limit") || len(v) != 1 || v[0] == "" {
			return 0, 0, errors.New("expected only before and limit, each with one non-empty value")
		}
	}
	before, err := parseNonNegativeInt64(values.Get("before"), 0)
	if err != nil {
		return 0, 0, errors.New("before must be a non-negative integer")
	}
	limit, err := parseBoundedInt(values.Get("limit"), 50, 1, 100)
	if err != nil {
		return 0, 0, errors.New("limit must be an integer from 1 to 100")
	}
	return before, limit, nil
}

func (s *server) listFavorites(w http.ResponseWriter, r *http.Request) {
	values, err := url.ParseQuery(r.URL.RawQuery)
	if err != nil {
		writeError(w, 400, "invalid_request", "invalid favorites query")
		return
	}
	before, limit, err := pageQuery(values)
	if err != nil {
		writeError(w, 400, "invalid_request", err.Error())
		return
	}
	page, err := s.store.snapshotMessagePage(r.Context(), before, limit, true, "")
	if err != nil {
		s.domainError(w, err)
		return
	}
	markCurrentSender(page.Messages, currentDevice(r).ID)
	w.Header().Set("Cache-Control", "no-store")
	writeJSON(w, 200, page)
}
