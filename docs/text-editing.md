# Editing posted text

> English | [简体中文](text-editing.zh-Hans.md)

Current source supports editing posted text on Web, Android and iOS. Any connected device can edit any text message, including one sent by another device. Original sender, creation time, identity and timeline position stay unchanged. A visible Edited marker identifies the change and its editor, named as senders are: the editor's shared name beside its connection name, resolved when the edit is read. An edit already on screen keeps the editor's name until that message is edited again or the timeline reloads. Files cannot be edited.

Edit opens a draft. Cancel discards it; Save is the only publishing action. Text must contain a non-whitespace character and fit within 64 KiB in UTF-8. Leaving the editing view, changing session or locking the app discards the active editor without submitting it.

Each save includes the exact version that was opened or explicitly reviewed. If another device changes the text first, the server returns a conflict instead of overwriting it. The editor preserves the draft, shows the latest posted text and requires **Use this version** (or the native review action) before another Save. Reviewing does not publish. An uncertain response is never retried automatically.

Clients poll edits independently from newly posted messages and deletions. They apply only newer versions, so a delayed successful response cannot replace a newer edit. Deleted messages do not reappear. Deletion while editing reports that the message was deleted and keeps the draft readable for copying, without replacing the unsent composer draft.

## Remove a preview

The editor lists the message's eligible website and YouTube cards below the text. Use a card's **×** to remove its preview, then **Save**. A preview-only change can be saved without changing the text. **Cancel** discards these removals. The original URL stays clickable.

Dismissal belongs to the shared message and its exact original URL token. Once saved, that token's card stays hidden on updated clients after reload, later edits and restoring older text. An older client editing the text without the new field cannot clear the dismissal. Other URLs keep their cards. The server also rejects metadata requests for a dismissed URL. This does not delete a file attachment or its original bytes.

## Read and restore edit history

Open **Edit history** in the editor to read retained versions, newest first. Load more to reach earlier versions. Each entry identifies its editor and its time when known. Choosing a version places that text in the current draft; only **Save** publishes it, against the current reviewed message version. It does not rewind the live edit version or erase intervening history. Concurrent edits still require explicit review.

The server retains the original text when the first edit is saved, then each saved version. For messages edited before this upgrade, only the text still present at upgrade can be preserved as a baseline; earlier discarded versions and unknown edit times cannot be reconstructed. History is confined to the message's timeline and disappears with message deletion, expiry or timeline cleanup. Copies in backups remain outside deletion.

The Web editor can be resized up to 150 vh, three times its earlier 50 vh ceiling. Android allows up to 18 visible editor lines instead of 6. iOS offers an adjustable height up to 660 pt instead of 220 pt; scrolling keeps the editing controls reachable on smaller displays.

## Compatibility and acceptance

`after_edit=0` opts in to the modern feed. The presence of `next_edit_cursor` and `edited_messages` announces editing; older servers leave Edit unavailable. A save uses `PUT /api/v1/messages/{id}/text` with `text` and `expected_edit_sequence`. The optional `dismissed_previews` array adds exact URL tokens permanently; omitting it or sending `[]` preserves earlier removals. Up to 128 tokens of at most 4096 UTF-8 bytes are retained per message. `GET /api/v1/messages/{id}/text-history` pages revisions with `before` and `limit`. The same endpoints exist under a named timeline. `X-Ferry-Preview-Dismissal: 1` and `X-Ferry-Text-History: 1` advertise these additions on join and session responses; clients keep ordinary editing usable against earlier servers. Legacy message projections retain their original fields.

Verify two clients editing the same row, Cancel without a request, a rejected stale version, explicit review followed by Save, independent edit pagination, deletion during editing and a late response after another edit or session change. Copy must use the current posted text. Edits should preserve the position of a reader browsing older messages, while a reader at the bottom continues following the latest content.

Acceptance for this change:

1. A preview title opens its original link; removing one card leaves the URL and other cards usable.
2. Cancel publishes nothing; saving only a removal synchronizes to a peer and survives reload, restart, later text edits and restoration.
3. Historical text loads in pages, and restoring it changes only the draft until Save.
4. A stale version, rejected save or failed history write publishes no partial text, preview or history change.
5. Pending deletion and cross-timeline reads cannot expose history; completing deletion removes its revisions and dismissals.
6. The larger editor remains usable with keyboard scrolling and narrow screens.
