# Fork main preservation

English | [简体中文](README.zh-Hans.md)

Main keeps the original fork history at 89fb8d528312b63b51e9785cd55291f2385176a3 and merges the final issue-5 series b1e08badcc93076d5c8107b299119b032876c79f. The upstream base is e92ddece369ab871f1de1d08242be8852e18a3c0. This fork synchronization is separate from the 13 upstream feature PRs and their immutable validation report.

The merge adopts the reviewed reconciled server/Web/native files. Files renamed or split by the maintainer are not copied back as duplicate implementations. Two actual Android behaviors from the fork are restored through separate commits on the current pipeline: session-persistent per-file/group progress and Saved/Open state, and link-preview settings with loaded/busy/error/retry plus honest uncertain-write handling. Their Android checks are recorded separately; the series' 210-test gate is not reused as proof of these new fork-only changes.

The release deployment examples, older feature screenshots, real-connector/dual-browser/upgrade tools and file-limit generator remain available. The generator's check mode compares numeric limits/defaults so it accepts upstream formatting; explicit write mode remains unchanged. No production binding is reformatted by this synchronization. The two unused native server-icon PNGs and their iOS asset metadata are retained under source-assets as history, outside native build targets.

[Preservation manifest](preservation.json) lists retained paths, archived assets and source-only files superseded by current implementations/tests. Some old source test assertions were reorganized or consolidated; retaining the history does not mean every old test file is copied unchanged. The optional real connector test was retained, not executed here; only the isolated upgrade smoke was run.

Workflow files remain byte-for-byte equal to the starting fork main. No Actions settings were changed or workflows manually dispatched. Main is pushed only after the separate fork-native gate. iOS still requires Apple/Xcode build and runtime validation.

## Fork-only validation

The main code snapshot is **44e80353bb043bc8c6897302d624cb91f98d1dcb**. Its Android tree is byte-for-byte equal to the tested fork snapshot **6c9e22a044f57af4e083609d4fec1ad985e14a9a**: **224 tests in 29 suites, zero failures/errors/skips**, plus a debug APK. [Exact Android record and log](android-validation.json). These 14 additional tests belong to the fork-only preservation, not the 13 upstream PRs. iOS did not change in these two commits; it still needs Apple/Xcode build and runtime validation.

The [sync validation record](validation.json) proves source and series ancestry, unchanged Go/Web/API/iOS code relative to the final series, and workflows unchanged relative to source main. The file-limit check passes all four current bindings. Temporary drift probes accept Go integer shifts and JS literals, reject JS int32 shifts and wrong limits; they never modify production files.

The PR-series report stays immutable at [d225b6b](https://github.com/Xalalau/ferry/blob/d225b6b6310055f57bb2cc0d2f935e026106451e/docs/porting/issue-5-final-13/README.md). This report covers later fork-only preservation. The Android source/port device screenshots and OS delivery checks remain pending; no device/emulator runtime was configured here.

Independent Backend review approved both fork-only commits without a blocking finding. It checked uncertain acknowledgements, stale session reads, close/reopen/lock/background transitions, and download action lifetime; no code changed after the 224-test gate.
