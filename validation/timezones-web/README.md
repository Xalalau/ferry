# Time display Server and Web validation

> English | [简体中文](README.zh-Hans.md)

This helper stays on `ci/ferry-display-timezones-web`, based on upstream `ce377d0795f7665b83c8f5d5a668a06484d04855`. It is not part of the product branch. Its manual `ci.yml` checks out a separate, exact 40-character commit from `Xalalau/ferry` and fails if checkout does not match the requested source.

The job pins Go 1.26.3, Node 24 and Playwright 1.65.2 with Chromium on Ubuntu 24.04. It runs repository policy, the theme palette check, Web syntax, full `go test -race -count=1 ./...`, `go vet ./...`, and builds Ferry. Every `internal/webui/*test.cjs` and `scripts/*.test.cjs` then runs with `--test-concurrency=1` against that binary. The broader internal glob includes the existing confirmation and local-lock test names. Independent checks continue after an earlier check fails; browser tests require a successful Ferry build. Skipped or interrupted work is never recorded as passing.

The artifact contains command logs, machine-readable check results, the requested and actual source SHAs, helper/workflow identities, observed tool versions, input and binary hashes, and SHA-256 checksums. The job also prints the small manifest and results into the Actions log. No native acceptance, Docker push, deployment, release or pull request is performed.

Dispatch through the repository owner's wrapper, substituting the agreed exact source commit:

```sh
/root/novidades.sh raposa workflow run ci.yml --repo Xalalau/ferry --ref ci/ferry-display-timezones-web -f source_sha=FULL_40_CHARACTER_SOURCE_SHA
```

Inspect the run, its final check outcomes and the source manifest before claiming validation. Re-run for a changed source SHA; an earlier green result does not validate later commits.
