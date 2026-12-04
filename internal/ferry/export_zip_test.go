package ferry

import (
	"archive/zip"
	"bytes"
	"context"
	"errors"
	"fmt"
	"hash/crc32"
	"io"
	"mime"
	"net/http"
	"net/http/httptest"
	"os"
	"path"
	"path/filepath"
	"strings"
	"testing"
	"time"
)

const zipLinkPath = "/api/v1/export/zip-link"

func zipURL(t *testing.T, h http.Handler, token string) (string, time.Time) {
	t.Helper()
	return postZIPLink(t, h, token, zipLinkPath, "")
}

func postZIPLink(t *testing.T, h http.Handler, token, endpoint, body string) (string, time.Time) {
	t.Helper()
	r := authenticatedRequest(t, h, http.MethodPost, endpoint, body, token)
	assertStatus(t, r, 201)
	assertJSONKeys(t, r.Body.Bytes(), "ZIP link", []string{"expires_at", "url"})
	var link struct {
		URL     string    `json:"url"`
		Expires time.Time `json:"expires_at"`
	}
	decodeResponse(t, r, &link)
	ticket, ok := strings.CutPrefix(link.URL, "/api/v1/export/downloads/")
	if _, canonical := hashDeviceToken(ticket); !ok || !canonical || ticket == token || link.Expires.IsZero() || r.Header().Get("Cache-Control") != "no-store" {
		t.Fatal("invalid ZIP link response")
	}
	return link.URL, link.Expires
}

func assertZIPHeaders(t *testing.T, h http.Header, archiveID string) {
	t.Helper()
	disp, args, err := mime.ParseMediaType(h.Get("Content-Disposition"))
	if err != nil || disp != "attachment" || args["filename"] != "Ferry-"+archiveID+".zip" || h.Get("Content-Type") != "application/zip" || h.Get("Cache-Control") != "private, no-store" || h.Get("X-Accel-Buffering") != "no" || h.Get("Content-Encoding") != "" || h.Get("Accept-Ranges") != "none" {
		t.Fatalf("wrong ZIP headers: %v", h)
	}
}

func TestZIPMatchesDirectoryExport(t *testing.T) {
	h, store := newRawTestApp(t, false)
	ctx := t.Context()
	a, b := joinEditDevice(t, h, "Author"), joinEditDevice(t, h, "编辑")
	verify := func(contents map[string]string) {
		t.Helper()
		p := getExport(t, h, a.Token, "limit=200")
		url, _ := zipURL(t, h, a.Token)
		w := authenticatedRequest(t, h, http.MethodGet, url, "", "")
		assertStatus(t, w, 200)
		assertZIPHeaders(t, w.Header(), p.ArchiveID)
		var transcript strings.Builder
		names := []string{"conversation.txt"}
		for _, item := range p.Items {
			transcript.WriteString(item.Entry)
			if item.File != nil {
				if !strings.HasPrefix(item.File.Path, "files/"+item.ID+"-") || path.Dir(item.File.Path) != "files" {
					t.Fatal("unsafe attachment path")
				}
				names = append(names, item.File.Path)
				contents[item.File.Path] = contents[item.ID]
			}
		}
		contents["conversation.txt"] = transcript.String()
		z, err := zip.NewReader(bytes.NewReader(w.Body.Bytes()), int64(w.Body.Len()))
		if err != nil || len(z.File) != len(names) {
			t.Fatalf("ZIP incomplete or contained extra data: %v", err)
		}
		for i, f := range z.File {
			want := contents[names[i]]
			if f.Name != names[i] || f.Method != zip.Store || f.CRC32 != crc32.ChecksumIEEE([]byte(want)) || f.UncompressedSize64 != uint64(len(want)) || f.CompressedSize64 != f.UncompressedSize64 {
				t.Fatalf("wrong name, size, method or CRC: %s", f.Name)
			}
			r, err := f.Open()
			if err != nil {
				t.Fatal(err)
			}
			got, err := io.ReadAll(r)
			r.Close()
			if err != nil || string(got) != want {
				t.Fatalf("wrong member bytes: %s", f.Name)
			}
		}
		for _, secret := range []string{a.Token, b.Token, path.Base(url), a.Device.ID, "must-not-export", "old draft", "recalled content", "SQLite format 3", ".ferry-receipts"} {
			if bytes.Contains(w.Body.Bytes(), []byte(secret)) {
				t.Fatal("unrelated or secret data in archive")
			}
		}
	}
	verify(map[string]string{}) // empty timeline still has the empty transcript
	assertStatus(t, authenticatedRequest(t, h, http.MethodPut, "/api/v1/settings/access", `{"password":"must-not-export"}`, b.Token), 200)
	m, err := store.CreateTextForDevice(ctx, a.Device, "old draft")
	if err != nil {
		t.Fatal(err)
	}
	putEdit(t, h, b, m, " 改\r\n\n\tlast line ", 0)
	if _, err := store.setFavorite(ctx, a.Device.ID, m.ID, true); err != nil {
		t.Fatal(err)
	}
	contents := make(map[string]string)
	for i := range zipFilePage + 1 {
		var body string
		if i != 0 {
			body = fmt.Sprintf("b\x00\xff%04d", i)
		}
		f, err := store.CreateFileForDevice(ctx, b.Device, `../../..\evil:相片?.png`, "image/png", strings.NewReader(body))
		if err != nil {
			t.Fatal(err)
		}
		contents[f.ID] = body
	}
	gone, err := store.CreateFileForDevice(ctx, b.Device, "gone", "text/plain", strings.NewReader("recalled content"))
	if err != nil {
		t.Fatal(err)
	}
	if err := store.RetractMessage(ctx, a.Device.ID, gone.ID); err != nil {
		t.Fatal(err)
	}
	verify(contents)
}

func TestActiveScopedZIPSurvivesSiblingEdit(t *testing.T) {
	d := newDownloadTest(t, "default file must stay out")
	a := newExportTestTimeline(t, d, d.phone.Token, "A")
	b := newExportTestTimeline(t, d, d.phone.Token, "B")
	ctxA, ctxB := withTimeline(t.Context(), a), withTimeline(t.Context(), b)
	other, err := d.store.CreateText(ctxB, "Sender", "B only")
	if err != nil {
		t.Fatal(err)
	}
	const body = "only A should be here"
	file, err := d.store.CreateFile(ctxA, "Sender", "a.bin", "application/octet-stream", strings.NewReader(body))
	if err != nil {
		t.Fatal(err)
	}
	if n, err := d.store.zipFileCount(ctxA, 1); err != nil || n != 1 {
		t.Fatalf("count crossed timelines: %d, %v", n, err)
	}
	base := "/api/v1/timelines/" + a + "/export"
	page := getExportAt(t, d, d.phone.Token, base, "")
	url, _ := postZIPLink(t, d, d.phone.Token, base+"/zip-link", "")
	head := authenticatedRequest(t, d, "HEAD", url, "", "")
	assertStatus(t, head, 200)
	assertZIPHeaders(t, head.Header(), page.ArchiveID)
	w := httptest.NewRecorder()
	hook := &zipTestWriter{ResponseWriter: w}
	hook.afterWrite = func(_ []byte) {
		hook.afterWrite = nil
		if _, err := d.store.EditText(ctxB, d.owner.Device.ID, other.ID, "B edited mid-transfer", 0); err != nil {
			t.Fatal(err)
		}
	}
	// A browser navigates to the canonical ticket URL without a Bearer. Even
	// an ambient request scope for B must not influence what the grant reads.
	d.ServeHTTP(hook, httptest.NewRequestWithContext(ctxB, "GET", "http://localhost"+url, nil))
	assertStatus(t, w, 200)
	assertZIPHeaders(t, w.Header(), page.ArchiveID)
	z, err := zip.NewReader(bytes.NewReader(w.Body.Bytes()), int64(w.Body.Len()))
	if hook.afterWrite != nil || err != nil || len(z.File) != 2 {
		t.Fatalf("sibling edit broke or contaminated active ZIP: %v", err)
	}
	item := transcriptItem(file, false)
	for name, want := range map[string]string{"conversation.txt": item.Entry, item.File.Path: body} {
		f, err := z.Open(name)
		if err != nil {
			t.Fatal(err)
		}
		data, err := io.ReadAll(f)
		f.Close()
		if err != nil || string(data) != want {
			t.Fatalf("%s: incorrect exported bytes, err=%v", name, err)
		}
	}
	// Removing the issuer's timeline between flush and seal must abort even
	// if the bytes and central directory have already been written.
	partial := httptest.NewRecorder()
	hook = &zipTestWriter{ResponseWriter: partial, onFlush: func() error {
		r := authenticatedRequest(t, d, "DELETE", "/api/v1/timelines/"+a, catalogPhrase("Delete timeline", page.Revision), d.owner.Token)
		assertStatus(t, r, 200)
		return nil
	}}
	serveAborted(t, d, hook, httptest.NewRequest("GET", "http://localhost"+url, nil))
	if _, err := zip.NewReader(bytes.NewReader(partial.Body.Bytes()), int64(partial.Body.Len())); err == nil {
		t.Fatal("sealed an archive after its timeline was deleted")
	}
	assertStatus(t, authenticatedRequest(t, d, "HEAD", url, "", ""), 404)
}

func TestZIPAdmission(t *testing.T) {
	d := newDownloadTest(t, "")
	issue := func() string {
		u, exp := zipURL(t, d, d.phone.Token)
		if !exp.Equal(d.now.Add(zipLinkLifetime)) {
			t.Fatal("incorrect expiration")
		}
		return u
	}
	for _, token := range []string{"", "invalid"} {
		w := authenticatedRequest(t, d, http.MethodPost, zipLinkPath, "", token)
		assertStatus(t, w, 401)
		if w.Header().Get("Cache-Control") != "no-store" {
			t.Fatal("cacheable rejection")
		}
	}
	for _, body := range []string{"{}", "\n"} {
		assertStatus(t, authenticatedRequest(t, d, http.MethodPost, zipLinkPath, body, d.phone.Token), 400)
	}
	chunked := httptest.NewRequest(http.MethodPost, "http://localhost"+zipLinkPath, strings.NewReader("x"))
	chunked.ContentLength = -1
	chunked.TransferEncoding = []string{"chunked"}
	chunked.Header.Set("Authorization", "Bearer "+d.phone.Token)
	rejection := httptest.NewRecorder()
	d.ServeHTTP(rejection, chunked)
	assertStatus(t, rejection, 400)
	u := issue()
	file := d.link(t)
	invalid := authenticatedRequest(t, d, http.MethodGet, "/api/v1/export/downloads/invalid", "", "")
	assertStatus(t, invalid, 404)
	denied := func(h http.Handler, url string) {
		t.Helper()
		w := authenticatedRequest(t, h, http.MethodGet, url, "", "")
		assertStatus(t, w, 404)
		if w.Body.String() != invalid.Body.String() || w.Header().Get("Cache-Control") != "no-store" || w.Header().Get("Content-Disposition") != "" {
			t.Fatal("distinguishable ticket failure")
		}
	}
	denied(d, strings.Replace(file, "/downloads/", "/export/downloads/", 1))
	denied(d, strings.Replace(u, "/export/downloads/", "/downloads/", 1))
	denied(d, "/api/v1/export/downloads/"+d.phone.Token)
	denied(newHandler(d.store, HandlerOptions{}, func() time.Time { return d.now }), u)
	d.now = d.now.Add(zipLinkLifetime)
	denied(d, u)
	u = issue()
	if _, err := d.store.setFavorite(t.Context(), d.owner.Device.ID, d.file.ID, true); err != nil {
		t.Fatal(err)
	}
	denied(d, u)
	u = issue()
	if _, err := d.store.db.Exec(`UPDATE timelines SET archive_id=lower(hex(randomblob(16))) WHERE id='default'`); err != nil {
		t.Fatal(err)
	}
	denied(d, u) // same revision, but not the original archive
	u = issue()
	if err := d.store.DeleteDevice(t.Context(), d.owner.Device.ID, d.phone.Device.ID); err != nil {
		t.Fatal(err)
	}
	denied(d, u)
	assertStatus(t, authenticatedRequest(t, d, http.MethodPost, zipLinkPath, "", d.phone.Token), 401)
	if _, err := d.store.db.Exec(`UPDATE timelines SET archive_id='../not-canonical' WHERE id='default'`); err != nil {
		t.Fatal(err)
	}
	assertStatus(t, authenticatedRequest(t, d, http.MethodPost, zipLinkPath, "", d.owner.Token), 500)
}

type zipTestWriter struct {
	http.ResponseWriter
	afterWrite func([]byte)
	onFlush    func() error
}

func (w *zipTestWriter) Write(p []byte) (int, error) {
	n, err := w.ResponseWriter.Write(p)
	if w.afterWrite != nil {
		w.afterWrite(p[:n])
	}
	return n, err
}
func (w *zipTestWriter) FlushError() error {
	if w.onFlush != nil {
		return w.onFlush()
	}
	return nil
}

func TestZIPReaderAndTicketLimits(t *testing.T) {
	d := newDownloadTest(t, strings.Repeat("x", zipBufferSize*2))
	archive := getExport(t, d, d.phone.Token, "").ArchiveID
	urls := make([]string, maxZIPLinks)
	for i := range urls {
		urls[i], _ = zipURL(t, d, d.phone.Token)
	}
	assertStatus(t, authenticatedRequest(t, d, http.MethodPost, zipLinkPath, "", d.phone.Token), 429)
	get := func(i int, code int) {
		assertStatus(t, authenticatedRequest(t, d, http.MethodGet, urls[i], "", ""), code)
	}
	var run func(int)
	run = func(i int) {
		w := httptest.NewRecorder()
		hook := &zipTestWriter{ResponseWriter: w}
		hook.afterWrite = func(p []byte) {
			hook.afterWrite = nil
			get(i, 429) // same ticket cannot fan out
			if i+1 < maxZIPReaders {
				run(i + 1)
				return
			}
			get(i+1, 429)
			head := authenticatedRequest(t, d, http.MethodHead, urls[i], "", "")
			assertStatus(t, head, 200)
			assertZIPHeaders(t, head.Header(), archive)
			if head.Body.Len() != 0 {
				t.Fatal("HEAD streamed a body")
			}
			r := httptest.NewRequest(http.MethodGet, "http://localhost"+urls[i], nil)
			r.Header.Set("Range", "bytes=1-3")
			probe := httptest.NewRecorder()
			d.ServeHTTP(probe, r)
			assertStatus(t, probe, 416)
			d.now = d.now.Add(zipLinkLifetime)
			get(0, 404)
			urls[i+1], _ = zipURL(t, d, d.phone.Token) // expired entries pruned, active slots not reset
			get(i+1, 429)
		}
		d.ServeHTTP(hook, httptest.NewRequest(http.MethodGet, "http://localhost"+urls[i], nil))
		if _, err := zip.NewReader(bytes.NewReader(w.Body.Bytes()), int64(w.Body.Len())); err != nil {
			t.Fatalf("admitted GET failed across expiry: %v", err)
		}
	}
	run(0)
	get(maxZIPReaders, 200)
}

func TestZIPPrebodySourceFailuresAndLightHEAD(t *testing.T) {
	for _, mode := range []string{"missing", "short", "directory"} {
		t.Run(mode, func(t *testing.T) {
			d := newDownloadTest(t, "short file")
			u, _ := zipURL(t, d, d.phone.Token)
			file := filepath.Join(d.store.blobsDir, d.file.ID+".blob")
			if err := os.Remove(file); err != nil {
				t.Fatal(err)
			}
			code := 500
			switch mode {
			case "missing":
				code = 404
			case "short":
				if err := os.WriteFile(file, []byte("x"), 0600); err != nil {
					t.Fatal(err)
				}
			case "directory":
				if err := os.Mkdir(file, 0700); err != nil {
					t.Fatal(err)
				}
			}
			assertStatus(t, authenticatedRequest(t, d, http.MethodHead, u, "", ""), 200)
			w := authenticatedRequest(t, d, http.MethodGet, u, "", "")
			assertStatus(t, w, code)
			if w.Header().Get("Content-Disposition") != "" || w.Header().Get("Content-Type") != "application/json" {
				t.Fatal("prebody error disguised as attachment")
			}
		})
	}
}

func serveAborted(t *testing.T, h http.Handler, w http.ResponseWriter, r *http.Request) {
	t.Helper()
	defer func() {
		if v := recover(); v != http.ErrAbortHandler {
			t.Fatalf("want transport abort, got %v", v)
		}
	}()
	h.ServeHTTP(w, r)
}

func TestZIPStreamAbortsWithoutSeal(t *testing.T) {
	for _, mode := range []string{"edit", "recall", "revoke", "truncate", "missing", "cancel", "late favorite", "text recalled at seal", "file recalled at seal", "pending recall at seal", "broken flush"} {
		t.Run(mode, func(t *testing.T) {
			d := newDownloadTest(t, strings.Repeat("media", zipBufferSize))
			text, err := d.store.CreateText(t.Context(), "author", "before")
			if err != nil {
				t.Fatal(err)
			}
			u, _ := zipURL(t, d, d.phone.Token)
			ctx, cancel := context.WithCancel(t.Context())
			defer cancel()
			w := httptest.NewRecorder()
			hook := &zipTestWriter{ResponseWriter: w}
			var bytesAtCancel int
			source := filepath.Join(d.store.blobsDir, d.file.ID+".blob")
			hook.afterWrite = func(p []byte) {
				if !bytes.Contains(p, []byte("mediamedia")) {
					return
				}
				hook.afterWrite = nil
				switch mode {
				case "edit":
					_, err = d.store.EditText(ctx, d.owner.Device.ID, text.ID, "changed", 0)
				case "recall":
					err = d.store.RetractMessage(ctx, d.owner.Device.ID, d.file.ID)
				case "revoke":
					err = d.store.DeleteDevice(ctx, d.owner.Device.ID, d.phone.Device.ID)
				case "truncate":
					err = os.Truncate(source, 1)
				case "missing":
					err = os.Remove(source)
				case "cancel":
					bytesAtCancel = w.Body.Len()
					cancel()
				}
				if err != nil {
					t.Fatal(err)
				}
			}
			hook.onFlush = func() error {
				switch mode {
				case "late favorite", "text recalled at seal", "file recalled at seal", "pending recall at seal":
					if !bytes.Contains(w.Body.Bytes(), []byte("PK\x01\x02")) ||
						!bytes.Contains(w.Body.Bytes(), []byte("before")) ||
						!bytes.Contains(w.Body.Bytes(), []byte("mediamedia")) {
						t.Fatal("expected the complete sources and central directory before the seal gate")
					}
				}
				switch mode {
				case "late favorite":
					_, err := d.store.setFavorite(ctx, d.owner.Device.ID, text.ID, true)
					return err
				case "text recalled at seal":
					return d.store.RetractMessage(ctx, d.owner.Device.ID, text.ID)
				case "file recalled at seal":
					return d.store.RetractMessage(ctx, d.owner.Device.ID, d.file.ID)
				case "pending recall at seal":
					// A durable intent hides the already copied original even
					// while its physical cleanup has not completed.
					_, err := d.store.db.ExecContext(ctx, "INSERT INTO retractions(message_id) VALUES(?)", d.file.ID)
					return err
				case "broken flush":
					return io.ErrClosedPipe
				}
				return nil
			}
			serveAborted(t, d, hook, httptest.NewRequestWithContext(ctx, http.MethodGet, "http://localhost"+u, nil))
			if !bytes.HasPrefix(w.Body.Bytes(), []byte("PK\x03\x04")) || bytes.Contains(w.Body.Bytes(), []byte(`{"error":`)) {
				t.Fatal("wrong partial response")
			}
			if _, err := zip.NewReader(bytes.NewReader(w.Body.Bytes()), int64(w.Body.Len())); err == nil {
				t.Fatal("sealed partial archive")
			}
			if mode == "cancel" {
				if w.Body.Len() != bytesAtCancel || bytesAtCancel >= int(d.file.File.Size) {
					t.Fatalf("continued writing a canceled file: %d bytes", w.Body.Len())
				}
				assertStatus(t, authenticatedRequest(t, d, http.MethodGet, u, "", ""), 200) // slot released
			}
		})
	}
}

func TestZIPTranscriptSpansPages(t *testing.T) {
	h, store := newRawTestApp(t, false)
	a := joinEditDevice(t, h, "Reader")
	const rows = zipTranscriptPage + 1
	const stamp = "2026-01-02T03:04:05Z"
	_, err := store.db.Exec(`WITH RECURSIVE n(i) AS (SELECT 1 UNION ALL SELECT i+1 FROM n WHERE i<?)
		INSERT INTO messages(id,kind,sender_name,text_body,created_at) SELECT printf('%032x',i),'text','Writer',printf('Row %d — 界',i),? FROM n`, rows, stamp)
	if err != nil {
		t.Fatal(err)
	}
	var want strings.Builder
	for i := 1; i <= rows; i++ {
		fmt.Fprintf(&want, "[%s] Writer\nRow %d — 界\n\n", stamp, i)
	}
	u, _ := zipURL(t, h, a.Token)
	w := authenticatedRequest(t, h, http.MethodGet, u, "", "")
	assertStatus(t, w, http.StatusOK)
	z, err := zip.NewReader(bytes.NewReader(w.Body.Bytes()), int64(w.Body.Len()))
	if err != nil {
		t.Fatal(err)
	}
	if len(z.File) != 1 || z.File[0].Name != "conversation.txt" {
		t.Fatal("expected only the transcript")
	}
	r, err := z.File[0].Open()
	if err != nil {
		t.Fatal(err)
	}
	defer r.Close()
	got, err := io.ReadAll(r)
	if err != nil || string(got) != want.String() {
		t.Fatalf("incorrect paged transcript: %q, %v", got, err)
	}
}

func TestZIPRejectsCountOverflowRatherThanDroppingFiles(t *testing.T) {
	d := newDownloadTest(t, "")
	ctx := t.Context()
	if n, err := d.store.zipFileCount(ctx, 1); n != 1 || err != nil {
		t.Fatalf("inclusive attachment limit: %d %v", n, err)
	}
	if _, err := d.store.zipFileCount(ctx, 0); !errors.Is(err, ErrTooLarge) {
		t.Fatalf("overflow did not fail: %v", err)
	} else {
		w := httptest.NewRecorder()
		(&server{}).zipError(w, err)
		assertStatus(t, w, 413)
	}
	if _, err := d.store.db.Exec(`INSERT INTO retractions(message_id) VALUES(?)`, d.file.ID); err != nil {
		t.Fatal(err)
	}
	if n, err := d.store.zipFileCount(ctx, 0); n != 0 || err != nil {
		t.Fatalf("counted a pending recall: %d %v", n, err)
	}
}

func TestZIPChangeStopsBeforeNextPageOrOriginal(t *testing.T) {
	for _, mode := range []string{"page", "file"} {
		t.Run(mode, func(t *testing.T) {
			h, s := newRawTestApp(t, false)
			d := joinEditDevice(t, h, "Peer")
			ctx := t.Context()
			const marker = "not on the wire"
			var target Message
			var err error
			if mode == "file" {
				for _, body := range []string{strings.Repeat("first", zipBufferSize), strings.Repeat(marker, 1024)} {
					target, err = s.CreateFile(ctx, "Sender", "same.txt", "text/plain", strings.NewReader(body))
					if err != nil {
						t.Fatal(err)
					}
				}
			} else {
				for i := range zipTranscriptPage + 1 {
					body := "first page"
					if i == 0 {
						body = strings.Repeat("x", MaxTextBytes)
					} else if i == zipTranscriptPage {
						body = strings.Repeat(marker, 1024)
					}
					target, err = s.CreateText(ctx, "Sender", body)
					if err != nil {
						t.Fatal(err)
					}
				}
			}
			u, _ := zipURL(t, h, d.Token)
			w := httptest.NewRecorder()
			hook := &zipTestWriter{ResponseWriter: w}
			hook.afterWrite = func(_ []byte) {
				hook.afterWrite = nil
				if _, err := s.setFavorite(ctx, d.Device.ID, target.ID, true); err != nil {
					t.Fatal(err)
				}
			}
			serveAborted(t, h, hook, httptest.NewRequest(http.MethodGet, "http://localhost"+u, nil))
			if hook.afterWrite != nil || bytes.Contains(w.Body.Bytes(), []byte(marker)) {
				t.Fatal("copied the next page or file after revision invalidation")
			}
		})
	}
}

func TestZIPSealWriteFailure(t *testing.T) {
	d := newDownloadTest(t, strings.Repeat("b", zipBufferSize))
	u, _ := zipURL(t, d, d.phone.Token)
	for _, cause := range []error{nil, io.ErrClosedPipe} {
		w := downloadWriter{ResponseRecorder: httptest.NewRecorder(), write: func(p []byte) (int, error) { return len(p) - 1, cause }}
		serveAborted(t, d, w, httptest.NewRequest(http.MethodGet, "http://localhost"+u, nil))
	}
	assertStatus(t, authenticatedRequest(t, d, http.MethodGet, u, "", ""), 200)
}

type zipMutationWriter struct {
	http.ResponseWriter
	after func()
}

func (w *zipMutationWriter) Write(p []byte) (int, error) {
	n, e := w.ResponseWriter.Write(p)
	if w.after != nil {
		f := w.after
		w.after = nil
		f()
	}
	return n, e
}

func (w *zipMutationWriter) FlushError() error { return nil }

func TestFullZIPTranscriptOriginalsAndRevisionSeal(t *testing.T) {
	h, s := newRawTestApp(t, false)
	d := joinEditDevice(t, h, "Exporter")
	text, err := s.CreateTextForDevice(t.Context(), d.Device, "notes in English 中文")
	if err != nil {
		t.Fatal(err)
	}
	file, err := s.CreateFileForDevice(t.Context(), d.Device, "a.bin", "application/octet-stream", strings.NewReader("\x00\xfforiginal"))
	if err != nil {
		t.Fatal(err)
	}
	issue := func() string {
		r := authenticatedRequest(t, h, "POST", "/api/v1/export/zip-link", "", d.Token)
		assertStatus(t, r, 201)
		var l struct {
			URL string `json:"url"`
		}
		decodeResponse(t, r, &l)
		return l.URL
	}
	u := issue()
	r := authenticatedRequest(t, h, "GET", u, "", "")
	assertStatus(t, r, 200)
	z, err := zip.NewReader(bytes.NewReader(r.Body.Bytes()), int64(r.Body.Len()))
	if err != nil {
		t.Fatal(err)
	}
	if len(z.File) != 2 || z.File[0].Name != "conversation.txt" || !strings.Contains(z.File[1].Name, file.ID) {
		t.Fatal("wrong ZIP content")
	}
	for i, f := range z.File {
		reader, e := f.Open()
		if e != nil {
			t.Fatal(e)
		}
		body, e := io.ReadAll(reader)
		reader.Close()
		if e != nil {
			t.Fatal(e)
		}
		if i == 0 && (!strings.Contains(string(body), *text.Text) || !strings.Contains(string(body), z.File[1].Name)) {
			t.Fatal("incomplete transcript")
		}
		if i == 1 && string(body) != "\x00\xfforiginal" {
			t.Fatal("original changed")
		}
	}
	assertStatus(t, authenticatedRequest(t, h, "POST", "/api/v1/export/zip-link", "{}", d.Token), 400)
	// Mutation after the first streamed bytes must prevent a valid central-directory seal.
	u = issue()
	w := httptest.NewRecorder()
	hook := &zipMutationWriter{ResponseWriter: w, after: func() {
		if _, e := s.EditText(t.Context(), d.Device.ID, text.ID, "changed", 0); e != nil {
			t.Fatal(e)
		}
	}}
	func() {
		defer func() {
			if p := recover(); p != http.ErrAbortHandler {
				t.Fatalf("expected transport abort, got %v", p)
			}
		}()
		h.ServeHTTP(hook, httptest.NewRequest("GET", "http://localhost"+u, nil))
	}()
	if _, err := zip.NewReader(bytes.NewReader(w.Body.Bytes()), int64(w.Body.Len())); err == nil {
		t.Fatal("changed export produced a complete ZIP")
	}
}

func TestSingleDownloadStatusDoesNotClaimLocalSave(t *testing.T) {
	h, s := newRawTestApp(t, false)
	a, b := joinEditDevice(t, h, "A"), joinEditDevice(t, h, "B")
	file, e := s.CreateFileForDevice(t.Context(), a.Device, "test.txt", "text/plain", strings.NewReader("hello"))
	if e != nil {
		t.Fatal(e)
	}
	r := authenticatedRequest(t, h, "POST", "/api/v1/files/"+file.ID+"/link", "", b.Token)
	assertStatus(t, r, 201)
	var l struct {
		URL string `json:"url"`
	}
	decodeResponse(t, r, &l)
	status := func(want string) {
		t.Helper()
		r := authenticatedRequest(t, h, "GET", l.URL+"/status", "", b.Token)
		assertStatus(t, r, 200)
		var p struct{ State string }
		decodeResponse(t, r, &p)
		if p.State != want {
			t.Fatalf("state %s want %s", p.State, want)
		}
	}
	status("pending")
	assertStatus(t, authenticatedRequest(t, h, "HEAD", l.URL, "", ""), 200)
	status("pending")
	assertStatus(t, authenticatedRequest(t, h, "GET", l.URL+"/status", "", a.Token), 404)
	assertStatus(t, authenticatedRequest(t, h, "GET", l.URL, "", ""), 200)
	status("sent")
	if e = s.DeleteDevice(t.Context(), a.Device.ID, b.Device.ID); e != nil {
		t.Fatal(e)
	}
	assertStatus(t, authenticatedRequest(t, h, "GET", l.URL, "", ""), 404)
}

// Another device's activity after issuance must not fail the download; the
// archive keeps what existed when it was issued.

func TestFullZIPIgnoresLaterMessages(t *testing.T) {
	h, s := newRawTestApp(t, false)
	d := joinEditDevice(t, h, "Exporter")
	other := joinEditDevice(t, h, "Phone")
	if _, err := s.CreateFileForDevice(t.Context(), d.Device, "kept.bin", "application/octet-stream", strings.NewReader("kept")); err != nil {
		t.Fatal(err)
	}
	r := authenticatedRequest(t, h, "POST", "/api/v1/export/zip-link", "", d.Token)
	assertStatus(t, r, 201)
	var l struct {
		URL string `json:"url"`
	}
	decodeResponse(t, r, &l)
	later, err := s.CreateTextForDevice(t.Context(), other.Device, "sent after the link")
	if err != nil {
		t.Fatal(err)
	}
	if _, err := s.CreateFileForDevice(t.Context(), other.Device, "later.bin", "application/octet-stream", strings.NewReader("later")); err != nil {
		t.Fatal(err)
	}
	assertStatus(t, authenticatedRequest(t, h, "PUT", "/api/v1/messages/"+later.ID+"/favorite", `{"favorite":true}`, other.Token), 200)
	r = authenticatedRequest(t, h, "GET", l.URL, "", "")
	assertStatus(t, r, 200)
	z, err := zip.NewReader(bytes.NewReader(r.Body.Bytes()), int64(r.Body.Len()))
	if err != nil {
		t.Fatal(err)
	}
	if len(z.File) != 2 || !strings.HasSuffix(z.File[1].Name, "-kept.bin") || bytes.Contains(r.Body.Bytes(), []byte("sent after the link")) {
		t.Fatal("archive does not match the issued snapshot")
	}
}
