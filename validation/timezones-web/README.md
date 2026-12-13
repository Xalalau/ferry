# Time display Server and Web validation

> English | [简体中文](README.zh-Hans.md)

This helper stays on `ci/ferry-display-timezones-web`, based on upstream `ce377d0795f7665b83c8f5d5a668a06484d04855`. It is not part of the product branch. Its manual `ci.yml` checks out a separate, exact 40-character commit from `Xalalau/ferry` and fails if checkout does not match the requested source.

## Checks and evidence

Both modes pin Go 1.26.3, Node 24 and Playwright 1.65.2 with Chromium on Ubuntu 24.04. They execute repository policy, the theme palette check, Web syntax and a new Ferry build. Every `internal/webui/*test.cjs` and `scripts/*.test.cjs` then runs with `--test-concurrency=1` against that binary. The broader internal glob includes the existing confirmation and local-lock test names. Independent checks continue after an earlier check fails; browser tests require a successful Ferry build. Skipped or interrupted work is never recorded as passing.

FFmpeg is installed explicitly, and the toolchain gate requires its AAC, MP3, FLAC and Opus encoders. The complete Web run must finish the existing playback, pause, seek and original-download assertions for all six compressed audio formats (m4a, mp3, flac, ogg, weba and aac). The helper records those test diagnostics and the Node summary in `media-coverage.json`; a missing format or any skipped case fails this gate. Fixture generation replaces six previously skipped nested cases, so the total test count can decrease while media coverage increases.

**Full mode** additionally executes `go test -race -count=1 ./...` and `go vet ./...`.

**Web mode** requires explicit receipts from an earlier run of the reviewed full-check helper `5bc4ff2575877cd61c125c99de242c849817fd42`. It downloads the selected artifact through the official action with digest mismatch treated as an error, verifies its internal checksums, run/attempt, exact source, Go version, commands and successful Go race/vet exit codes. The prior overall run may have failed or been interrupted in Web; only its completed Go checks are reused.

Web mode checks out both exact source commits, hashes every tracked file (including executable mode and symlink targets), and permits differences only in `internal/webui/*test.cjs` or `scripts/*.test.cjs`. Every other file—including Go source, Go tests, dependencies and embedded Web assets—must be identical. It records per-file fingerprints, the explicit diff and equal product/Go tree hashes, and confirms the product hash again after the new tests finish. Any broader change requires full mode.

The artifact contains command logs, machine-readable check results, requested and actual source SHAs, helper/workflow identities, observed tool versions, input and binary hashes, and recursive SHA-256 checksums. Web mode also carries the original Go receipt and source-equality proof. Its race/vet statuses are **reused**, with `executed_in_this_run: false`; they are not reported as executed passes. `validation_complete` describes the selected mode, while `all_required_checks_passed` stays false for Web mode because the full set was not executed here. The job summary states this distinction.

The job also prints the small manifest and results into the Actions log. No native acceptance, Docker push, deployment, release or pull request is performed.

## Dispatch

Use the repository owner's wrapper and the agreed exact commits:

```sh
/root/novidades.sh raposa workflow run ci.yml --repo Xalalau/ferry --ref ci/ferry-display-timezones-web -f source_sha=FULL_40_CHARACTER_SOURCE_SHA -f mode=full
```

When only Web tests changed after completed Go validation:

```sh
/root/novidades.sh raposa workflow run ci.yml --repo Xalalau/ferry --ref ci/ferry-display-timezones-web -f source_sha=FINAL_40_CHARACTER_SOURCE_SHA -f mode=web -f go_receipt_run=GO_VALIDATION_RUN_ID -f go_source_sha=GO_VALIDATED_40_CHARACTER_SOURCE_SHA -f go_receipt_attempt=1
```

Inspect the run, final check outcomes, exact-source manifest and any reuse proof before claiming validation. A green result for another commit does not automatically validate later changes.
