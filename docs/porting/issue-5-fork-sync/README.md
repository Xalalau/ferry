# Fork main preservation

English | [简体中文](README.zh-Hans.md)

Main keeps the original fork history at 89fb8d528312b63b51e9785cd55291f2385176a3 and merges the final issue-5 series b1e08badcc93076d5c8107b299119b032876c79f. The upstream base is e92ddece369ab871f1de1d08242be8852e18a3c0. This fork synchronization is separate from the 13 upstream feature PRs and their immutable validation report.

The merge adopts the reviewed reconciled server/Web/native files. Files renamed or split by the maintainer are not copied back as duplicate implementations. Two actual Android behaviors from the fork are restored through separate commits on the current pipeline: session-persistent per-file/group progress and Saved/Open state, and link-preview settings with loaded/busy/error/retry plus honest uncertain-write handling. Their Android checks are recorded separately; the series' 210-test gate is not reused as proof of these new fork-only changes.

The release deployment examples, older feature screenshots, real-connector/dual-browser/upgrade tools and file-limit generator remain available. The generator's check mode compares numeric limits/defaults so it accepts upstream formatting; explicit write mode remains unchanged. No production binding is reformatted by this synchronization. The two unused native server-icon PNGs and their iOS asset metadata are retained under source-assets as history, outside native build targets.

[Preservation manifest](preservation.json) lists retained paths, archived assets and source-only files superseded by current implementations/tests. Some old source test assertions were reorganized or consolidated; retaining the history does not mean every old test file is copied unchanged. The optional real connector test was retained, not executed here; only the isolated upgrade smoke was run.

Workflow files remain byte-for-byte equal to the starting fork main. No Actions settings were changed or workflows manually dispatched. Main is pushed only after the separate fork-native gate. iOS still requires Apple/Xcode build and runtime validation.
