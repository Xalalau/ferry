# Android Release APK — verified final fork main

English | [简体中文](README.zh-Hans.md)

The final remote `Xalalau/ferry:main` is **`de76d32af5e707daa8d3dc535145874fa39276d1`**, exactly the commit used to build this signed APK. [Final main verification](final-main-verification.json) links that full commit, the accepted platform CI runs, unchanged fork-only Compose file, APK digest and original build receipts.

The build ran from the pinned integration candidate while iOS validation continued. Main was promoted only after the product was accepted. The original build provenance still records its candidate origin and pending delivery status at build time; it has not been rewritten to claim a main checkout. The separate final verification closes that delivery condition.

## APK and validation

- File: **`ferry-release-de76d32af5e7.apk`**; 10,511,995 bytes.
- SHA-256: `70d43fa8095db7842f595a8d5b8c6312efbabdccfe11faa2bf1f9be4509e1d68`.
- Release 1.0.3 (version code 5), package `com.max1874.ferry`; not debuggable.
- Minimum Android API 26; target 35; compile 37.
- [Release CI](https://github.com/Xalalau/ferry/actions/runs/48942418902): 376 tests across 52 suites passed, with no failures, errors or skips. Release lint reports 40 warnings and 2 hints, with no Error/Fatal findings.
- APK Signature Scheme v2 and ZIP alignment passed. Review certificate SHA-256: `49f3eb62920f72a4cedab43d355baf21f26abb1bc733cb13073c83c58186d6d7`.
- All 188 Android build-input hashes match the exact Git archive for the source commit.

The APK uses the same dedicated review test certificate as the earlier Release review build. It is not signed with a production key. No private signing material is present in these receipts.

## Public evidence

[Candidate acceptance](candidate-acceptance.json) records the original artifact ZIP digest, file allowlist, source archive comparison and signing checks. [Build provenance](build/provenance.json) records the actual workflow and checkout. [Original artifact checksums](build/original-artifact-SHA256SUMS) refer to the complete CI artifact, including the APK. The APK binary is available in the linked CI artifact and the task delivery; it is intentionally excluded from this evidence branch.

The [iOS After acceptance](ios-after-acceptance.json) and its [frozen integration proof](integration-source-proof-at-ios-acceptance.json) preserve acceptance before main promotion. The [delivery-time proof](integration-source-proof-at-delivery.json) records the final main. Their original bytes are bound by the corresponding SHA-256 fields in these receipts.

[SHA256SUMS](SHA256SUMS) covers every public file staged in this directory, independently of the original complete-artifact checksum list.
