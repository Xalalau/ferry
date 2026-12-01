package ferry

import (
	"io"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

// Every stored file is a messages row, whatever its timeline, group or expiry.
// The restart must keep each of them and remove only the unfinished upload.
func TestOrphanBlobRecoveryKeepsEveryReferencedBlob(t *testing.T) {
	dir, ctx := t.TempDir(), t.Context()
	store := openIntegrationStore(t, dir)
	_, hash, err := newDeviceToken()
	if err != nil {
		t.Fatal(err)
	}
	owner, err := store.CreateDevice(ctx, "Mac", hash)
	if err != nil {
		t.Fatal(err)
	}
	named, err := store.addTimeline(ctx, owner.ID, "Work")
	if err != nil {
		t.Fatal(err)
	}
	limit, err := store.maxFileBytes(ctx)
	if err != nil {
		t.Fatal(err)
	}
	type stored struct{ timeline, id, body string }
	var kept []stored
	keep := func(timeline, body, batch string, expiresIn int64) Message {
		t.Helper()
		m, err := store.createExpiringBatchFile(withTimeline(ctx, timeline), owner, body+".txt", "text/plain", batch, expiresIn, limit, strings.NewReader(body))
		if err != nil {
			t.Fatal(err)
		}
		kept = append(kept, stored{timeline, m.ID, body})
		return m
	}
	keep(defaultTimelineID, "default", "", 0)
	keep(named.ID, "named", "", 0)
	batch := strings.Repeat("d", 32)
	first, second := keep(named.ID, "first member", batch, 0), keep(named.ID, "second member", batch, 0)
	if first.BatchID == "" || first.BatchID != second.BatchID {
		t.Fatalf("files were not grouped: %q %q", first.BatchID, second.BatchID)
	}
	if expiring := keep(named.ID, "expiring", "", minCleanupSeconds); expiring.ExpiresAt == "" {
		t.Fatal("file has no expiry")
	}

	blob := func(char string) string { return filepath.Join(store.blobsDir, strings.Repeat(char, 32)+".blob") }
	abandoned := blob("a")
	if err := os.WriteFile(abandoned, []byte("unfinished upl"), 0o600); err != nil {
		t.Fatal(err)
	}
	// Not uploads: the sweep must leave these names to whoever owns them.
	staged := filepath.Join(store.blobsDir, ".ai-"+strings.Repeat("e", 32), strings.Repeat("f", 32))
	directory, link, other := blob("b"), blob("c"), filepath.Join(store.blobsDir, "notes.txt")
	for _, path := range []string{filepath.Dir(staged), directory} {
		if err := os.Mkdir(path, 0o700); err != nil {
			t.Fatal(err)
		}
	}
	for _, path := range []string{staged, filepath.Join(directory, "inside"), other} {
		if err := os.WriteFile(path, []byte("not an upload"), 0o600); err != nil {
			t.Fatal(err)
		}
	}
	if err := os.Symlink(other, link); err != nil {
		t.Fatal(err)
	}
	if err := store.Close(); err != nil {
		t.Fatal(err)
	}

	store = openIntegrationStore(t, dir)
	if _, err := os.Lstat(abandoned); !os.IsNotExist(err) {
		t.Fatalf("unfinished upload survived the restart: %v", err)
	}
	for _, path := range []string{staged, filepath.Join(directory, "inside"), other, link} {
		if _, err := os.Lstat(path); err != nil {
			t.Fatalf("restart removed an entry that is not an upload: %v", err)
		}
	}
	for _, want := range kept {
		message, file, err := store.OpenFile(withTimeline(ctx, want.timeline), want.id)
		if err != nil {
			t.Fatalf("%q is gone after the restart: %v", want.body, err)
		}
		body, err := io.ReadAll(file)
		file.Close()
		if err != nil || string(body) != want.body || message.ID != want.id {
			t.Fatalf("%q changed after the restart: %q %v", want.body, body, err)
		}
	}
	var grouped int
	if err := store.db.QueryRow(`SELECT count(*) FROM messages WHERE timeline_id=? AND batch_id=?`, named.ID, first.BatchID).Scan(&grouped); err != nil || grouped != 2 {
		t.Fatalf("group members after the restart: %d %v", grouped, err)
	}
}

// An Agent result links its staged files to their final names before its
// messages commit. After a crash the sweep drops the links no message owns and
// nothing else: the staging directory stays with the recovery that recorded it.
func TestOrphanBlobRecoveryLeavesAgentStagingToItsOwnRecovery(t *testing.T) {
	f, p := artifactJob(t, "")
	artifactPost(f, artifactPrefix(t, p)+artifactHeader("committed.txt", "text/plain")+"settled"+artifactTestEnd, 200)
	committed := f.history()[0].ID
	ticket := testAIID(t)
	if _, err := f.store.db.Exec(`INSERT INTO ai_artifact_intake VALUES(1,?,?)`, ticket, f.settings.Revision); err != nil {
		t.Fatal(err)
	}
	staging, err := f.store.openArtifactDir(t.Context(), ticket)
	if err != nil {
		t.Fatal(err)
	}
	blobs, data := f.store.blobsDir, filepath.Dir(f.store.blobsDir)
	final := func(id string) string { return filepath.Join(blobs, id+".blob") }
	if err := os.Link(final(committed), filepath.Join(staging, committed)); err != nil {
		t.Fatal(err)
	}
	uncommitted := testAIID(t)
	if err := os.WriteFile(filepath.Join(staging, uncommitted), []byte("stage"), 0o600); err != nil {
		t.Fatal(err)
	}
	if err := os.Link(filepath.Join(staging, uncommitted), final(uncommitted)); err != nil {
		t.Fatal(err)
	}
	if err := f.store.Close(); err != nil {
		t.Fatal(err)
	}

	if err := cleanupOrphanBlobs(t.Context(), filepath.Join(data, "ferry.db"), blobs); err != nil {
		t.Fatal(err)
	}
	if _, err := os.Lstat(final(uncommitted)); !os.IsNotExist(err) {
		t.Fatalf("uncommitted artifact link survived the sweep: %v", err)
	}
	if entries, err := os.ReadDir(staging); err != nil || len(entries) != 2 {
		t.Fatalf("sweep touched the staging directory: %v %v", entries, err)
	}

	f.store = openIntegrationStore(t, data)
	f.h = NewHandler(f.store, HandlerOptions{})
	artifactDisk(t, f, 1)
	if r := f.req("GET", f.root+"/files/"+committed, f.peer.Token, nil, 200); r.Body.String() != "settled" {
		t.Fatal("lost settled bytes")
	}
}

// Blobs beside a database that cannot vouch for them are a restore gone wrong,
// not abandoned uploads.
func TestOrphanBlobRecoveryRefusesBlobsItCannotCheck(t *testing.T) {
	for name, prepare := range map[string]func(*testing.T, string){
		"no database": func(*testing.T, string) {},
		"no messages table": func(t *testing.T, path string) {
			if err := os.WriteFile(path, nil, 0o600); err != nil {
				t.Fatal(err)
			}
		},
	} {
		t.Run(name, func(t *testing.T) {
			dir := t.TempDir()
			blob := filepath.Join(dir, "blobs", strings.Repeat("a", 32)+".blob")
			if err := os.Mkdir(filepath.Dir(blob), 0o700); err != nil {
				t.Fatal(err)
			}
			if err := os.WriteFile(blob, []byte("restored file"), 0o600); err != nil {
				t.Fatal(err)
			}
			prepare(t, filepath.Join(dir, "ferry.db"))
			if store, err := OpenStore(t.Context(), dir); err == nil {
				store.Close()
				t.Fatal("opened a store whose blobs no database vouches for")
			}
			if body, err := os.ReadFile(blob); err != nil || string(body) != "restored file" {
				t.Fatalf("refused start still changed the blob: %q %v", body, err)
			}
		})
	}
}
