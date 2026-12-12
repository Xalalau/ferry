# Ferry Android Release review APK — integration candidate

[简体中文](README.zh-Hans.md)

Source: Xalalau/ferry refs/heads/work/ferry-compact-composer-main-integration at 77297c6aa00098bdc8c61e886aa0b5b128406790.
The integration checkout matched this exact pinned commit before any build or signing. This does not verify or promote fork main.
Build variant: release. Debuggable: false. Minimum Android API: 26 (Android 8.0).
Final main verification: pending. Do not deliver this as the final-main APK until a separate final-main-verification.json receipt confirms that remote Xalalau/ferry refs/heads/main equals the exact source commit above. A matching Android tree alone is insufficient. If the final source commit changes, this artifact is superseded and must be rebuilt from that commit.
This artifact contains the APK and public build evidence only.
The APK uses a dedicated, persistent review-only test Release identity, not a production key. It uses the same public signing certificate as the earlier de76d32 Release APK and cannot update the earlier Debug APKs in place.
The candidate checkout commit, Debug unit tests, Release lint/build, APK signature/certificate, non-debuggable flag, alignment and digest were verified during the job.
