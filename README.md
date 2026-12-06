# Ferry PR review images

This branch hosts review images independently of the application changes. The PR descriptions embed immutable commit URLs so reviewers can inspect the results without downloading test artifacts.

- `android-message-actions.png` and `android-attachment-actions.png`: actual production Compose popups captured with Robolectric API 36 native graphics from `fix/native-menu-icons`, using the opt-in `FERRY_SCREENSHOTS` test hooks. These are test-runtime renders, not photographs or physical-device screenshots.
- `markdown-before-install-retry.webp`: original screenshot provided by Xalalau showing the stale installed APK displaying literal Markdown markers.
- `markdown-after-reinstall.webp`: original screenshot provided by Xalalau after uninstalling and reinstalling the supplied APK on Android 16. The live `teste` message is bold. The earlier screenshot displayed as an image inside the conversation is not live Markdown output.

The reporter explicitly authorized using the provided screenshots in the Markdown PR. They are reproduced unchanged. The source-code PRs do not add these binary files to upstream main.

## Responsive composer

The responsive composer images use application source at `7488452ec6404f062b2d45a1998d9175b5765e4b`. `android-composer-360.png` and `android-composer-800.png` capture the production native composer under Robolectric API 36. The Web images show the packaged UI and real compiled server in Chromium 158: a wide editor, a narrow editor, and enlarged text. The blue selections demonstrate the selection retained during layout changes.
