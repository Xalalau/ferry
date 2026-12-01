package ferry

import (
	"errors"
	"fmt"
	"io"
	"net/http"
	"net/http/httptest"
	"os"
	"strings"
	"testing"
	"time"
)

const fileLimitPath = "/api/v1/settings/file-limit"

func readFileLimitSetting(t *testing.T, h http.Handler, token string) int64 {
	t.Helper()
	w := authenticatedRequest(t, h, "GET", fileLimitPath, "", token)
	assertStatus(t, w, http.StatusOK)
	assertJSONKeys(t, w.Body.Bytes(), "file limit", []string{"max_file_bytes"})
	var setting fileLimitSetting
	decodeResponse(t, w, &setting)
	return setting.MaxFileBytes
}

func putFileLimit(t *testing.T, h http.Handler, token string, value, expected int64) *httptest.ResponseRecorder {
	t.Helper()
	return authenticatedRequest(t, h, "PUT", fileLimitPath, fmt.Sprintf(`{"max_file_bytes":%d,"expected_max_file_bytes":%d}`, value, expected), token)
}

func TestFileLimitDefaultsAndReachesSession(t *testing.T) {
	h, _ := newRawTestApp(t, false)
	owner := joinEditDevice(t, h, "Owner")
	if got := readFileLimitSetting(t, h, owner.Token); got != DefaultMaxFileBytes || DefaultMaxFileBytes != 512<<20 || MaxFileBytes != 56<<30 {
		t.Fatalf("default limit = %d (default %d, bound %d)", got, DefaultMaxFileBytes, MaxFileBytes)
	}
	session := func() int64 {
		w := authenticatedRequest(t, h, "GET", "/api/v1/session", "", owner.Token)
		assertStatus(t, w, http.StatusOK)
		var body struct {
			MaxFileBytes int64 `json:"max_file_bytes"`
		}
		decodeResponse(t, w, &body)
		return body.MaxFileBytes
	}
	if got := session(); got != DefaultMaxFileBytes {
		t.Fatalf("session limit = %d", got)
	}
	w := putFileLimit(t, h, owner.Token, MaxFileBytes, DefaultMaxFileBytes)
	assertStatus(t, w, http.StatusOK)
	if got := readFileLimitSetting(t, h, owner.Token); got != MaxFileBytes || session() != MaxFileBytes {
		t.Fatalf("limit after raising to the bound = %d", got)
	}
	join := requestJSON(t, h, http.MethodPost, "/api/v1/access/join", `{"device_name":"Late","password":""}`)
	assertStatus(t, join, http.StatusCreated)
	var claim struct {
		MaxFileBytes int64 `json:"max_file_bytes"`
	}
	decodeResponse(t, join, &claim)
	if claim.MaxFileBytes != MaxFileBytes {
		t.Fatalf("join reported limit %d", claim.MaxFileBytes)
	}
	assertStatus(t, putFileLimit(t, h, owner.Token, 1, MaxFileBytes), http.StatusOK)
	if got := readFileLimitSetting(t, h, owner.Token); got != 1 || session() != 1 {
		t.Fatalf("limit after lowering to one byte = %d", got)
	}
}

func TestFileLimitRejectsInvalidValues(t *testing.T) {
	h, _ := newRawTestApp(t, false)
	owner := joinEditDevice(t, h, "Owner")
	for _, body := range []string{
		`{"max_file_bytes":0,"expected_max_file_bytes":536870912}`,
		`{"max_file_bytes":-1,"expected_max_file_bytes":536870912}`,
		fmt.Sprintf(`{"max_file_bytes":%d,"expected_max_file_bytes":536870912}`, MaxFileBytes+1),
		`{"max_file_bytes":1.5,"expected_max_file_bytes":536870912}`,
		`{"max_file_bytes":1e3,"expected_max_file_bytes":536870912}`,
		`{"max_file_bytes":"1024","expected_max_file_bytes":536870912}`,
		`{"max_file_bytes":null,"expected_max_file_bytes":536870912}`,
		`{"max_file_bytes":99999999999999999999,"expected_max_file_bytes":536870912}`,
		`{"max_file_bytes":1024}`,
		`{"max_file_bytes":1024,"expected_max_file_bytes":0}`,
		`{"max_file_bytes":1024,"expected_max_file_bytes":536870912,"extra":1}`,
		`{"max_file_bytes":1024,"max_file_bytes":2048,"expected_max_file_bytes":536870912}`,
		`[1024]`,
	} {
		w := authenticatedRequest(t, h, "PUT", fileLimitPath, body, owner.Token)
		if w.Code != http.StatusBadRequest || errorCode(t, w) != "invalid_request" {
			t.Fatalf("%s = %d %s", body, w.Code, w.Body)
		}
	}
	r := httptest.NewRequest("PUT", "http://127.0.0.1"+fileLimitPath, strings.NewReader(`{"max_file_bytes":1024,"expected_max_file_bytes":536870912}`))
	r.Header.Set("Authorization", "Bearer "+owner.Token)
	w := httptest.NewRecorder()
	h.ServeHTTP(w, r)
	assertStatus(t, w, http.StatusUnsupportedMediaType)
	if got := readFileLimitSetting(t, h, owner.Token); got != DefaultMaxFileBytes {
		t.Fatalf("rejected writes changed the limit to %d", got)
	}
}

func TestFileLimitConflictAndPermissions(t *testing.T) {
	h, _ := newRawTestApp(t, false)
	owner := joinEditDevice(t, h, "Owner")
	other := joinEditDevice(t, h, "Other")
	assertStatus(t, putFileLimit(t, h, other.Token, 1<<30, DefaultMaxFileBytes), http.StatusOK)
	// The owner still shows the old value: its save must not overwrite.
	w := putFileLimit(t, h, owner.Token, 2<<30, DefaultMaxFileBytes)
	if w.Code != http.StatusConflict || errorCode(t, w) != "file_limit_changed" {
		t.Fatalf("stale write = %d %s", w.Code, w.Body)
	}
	if got := readFileLimitSetting(t, h, owner.Token); got != 1<<30 {
		t.Fatalf("conflicting write changed the limit to %d", got)
	}

	assertStatus(t, authenticatedRequest(t, h, "GET", fileLimitPath, "", ""), http.StatusUnauthorized)
	assertStatus(t, putFileLimit(t, h, "", 1, 1<<30), http.StatusUnauthorized)
	type issued struct{ Token string }
	var reader, writer issued
	decodeResponse(t, authenticatedRequest(t, h, "POST", integrationSettingsPath, `{"name":"Backup"}`, owner.Token), &reader)
	decodeResponse(t, authenticatedRequest(t, h, "POST", integrationSettingsPath, `{"name":"Writer","scope":"read_write"}`, owner.Token), &writer)
	// Integrations that may send files may read the limit; none may change it.
	if got := readFileLimitSetting(t, h, writer.Token); got != 1<<30 {
		t.Fatalf("integration read = %d", got)
	}
	assertStatus(t, authenticatedRequest(t, h, "GET", fileLimitPath, "", reader.Token), http.StatusForbidden)
	assertStatus(t, putFileLimit(t, h, writer.Token, 1, 1<<30), http.StatusForbidden)
	assertStatus(t, putFileLimit(t, h, reader.Token, 1, 1<<30), http.StatusForbidden)
	if got := readFileLimitSetting(t, h, owner.Token); got != 1<<30 {
		t.Fatalf("forbidden writes changed the limit to %d", got)
	}
}

// countingReader records how much of a request body the server consumed.
type countingReader struct {
	io.Reader
	n int64
}

func (r *countingReader) Read(p []byte) (int, error) {
	n, err := r.Reader.Read(p)
	r.n += int64(n)
	return n, err
}

func TestUploadsEnforceTheCurrentLimit(t *testing.T) {
	store := openTestStore(t)
	handler := testHandlerForStore(t, store)
	const limit = 1000
	assertStatus(t, requestJSON(t, handler, "PUT", fileLimitPath, fmt.Sprintf(`{"max_file_bytes":%d,"expected_max_file_bytes":%d}`, limit, DefaultMaxFileBytes)), http.StatusOK)
	for _, size := range []int{limit - 1, limit} {
		w := multipartRequest(t, handler, "fits.bin", make([]byte, size), nil)
		assertStatus(t, w, http.StatusCreated)
	}
	before, _, err := store.ListMessages(t.Context(), 0, 10)
	if err != nil || len(before) != 2 {
		t.Fatalf("accepted uploads = %d, %v", len(before), err)
	}
	over := multipartRequest(t, handler, "one-over.bin", make([]byte, limit+1), nil)
	assertStatus(t, over, http.StatusRequestEntityTooLarge)
	if code := errorCode(t, over); code != "payload_too_large" {
		t.Fatalf("one byte over the limit = %s", code)
	}
	// Unknown length: the server must stop reading soon after the limit,
	// not drain the remaining 64 MiB, and must name the limit.
	body, contentType := streamingMultipart(t, "over.bin", 64<<20)
	counted := &countingReader{Reader: body}
	r := httptest.NewRequest("POST", "http://127.0.0.1/api/v1/messages/file", counted)
	r.ContentLength = -1
	r.Header.Set("Content-Type", contentType)
	w := httptest.NewRecorder()
	handler.ServeHTTP(w, r)
	assertStatus(t, w, http.StatusRequestEntityTooLarge)
	if errorCode(t, w) != "payload_too_large" || !strings.Contains(w.Body.String(), "maximum file size of 1000 B (1000 bytes)") {
		t.Fatalf("over-limit reply = %s", w.Body)
	}
	if counted.n > limit+256<<10 {
		t.Fatalf("server read %d bytes of an upload over a %d byte limit", counted.n, limit)
	}
	// A declared length past the limit and framing is rejected before reading.
	r = httptest.NewRequest("POST", "http://127.0.0.1/api/v1/messages/file", iotestErrReader{})
	r.ContentLength = limit + multipartOverhead + 1
	r.Header.Set("Content-Type", contentType)
	w = httptest.NewRecorder()
	handler.ServeHTTP(w, r)
	if w.Code != http.StatusRequestEntityTooLarge || !strings.Contains(w.Body.String(), "(1000 bytes)") {
		t.Fatalf("declared over-limit reply = %d %s", w.Code, w.Body)
	}
	after, _, err := store.ListMessages(t.Context(), 0, 10)
	if err != nil || len(after) != 2 {
		t.Fatalf("messages after rejected uploads = %d, %v", len(after), err)
	}
	if blobs, err := os.ReadDir(store.blobsDir); err != nil || len(blobs) != len(before) {
		t.Fatalf("blobs after rejected uploads = %v, %v", blobs, err)
	}
}

type iotestErrReader struct{}

func (iotestErrReader) Read([]byte) (int, error) { return 0, errors.New("body must not be read") }

func TestAgentMediaUploadsEnforceTheCurrentLimit(t *testing.T) {
	f := newJobsFixture(t)
	assertStatus(t, putFileLimit(t, f.h, f.peer.Token, 4, DefaultMaxFileBytes), http.StatusOK)
	f.mediaFile(f.root, f.owner.Token, "", "four")
	req := httptest.NewRequest("POST", "http://127.0.0.1"+f.root+"/messages/file", strings.NewReader(uploadHeader+"five!\r\n--test--\r\n"))
	req.Header.Set("Authorization", "Bearer "+f.owner.Token)
	req.Header.Set("Content-Type", "multipart/form-data; boundary=test")
	w := httptest.NewRecorder()
	f.h.ServeHTTP(w, req)
	if w.Code != http.StatusRequestEntityTooLarge || !strings.Contains(w.Body.String(), "maximum file size of 4 B (4 bytes)") {
		t.Fatalf("Agent media over the limit = %d %s", w.Code, w.Body)
	}
}

func TestFormatFileLimit(t *testing.T) {
	for limit, want := range map[int64]string{1: "1 B", 1023: "1023 B", 1024: "1 KB", 1536: "1.5 KB", 1500: "1.46 KB",
		DefaultMaxFileBytes: "512 MB", 1 << 30: "1 GB", MaxFileBytes: "56 GB"} {
		if got := formatFileLimit(limit); got != want {
			t.Errorf("formatFileLimit(%d) = %q, want %q", limit, got, want)
		}
	}
}

func TestTransferBudgetGrowsWithTheFile(t *testing.T) {
	if transferTimeout(0) != 40*time.Minute || transferTimeout(DefaultMaxFileBytes) != 40*time.Minute {
		t.Fatalf("budget up to 512 MiB = %v / %v", transferTimeout(0), transferTimeout(DefaultMaxFileBytes))
	}
	// 56 GiB at the 64 MiB per 5 minutes floor rate.
	if got := transferTimeout(MaxFileBytes); got < 74*time.Hour || got > 75*time.Hour {
		t.Fatalf("budget for the bound = %v", got)
	}
}
