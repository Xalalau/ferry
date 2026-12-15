# iOS: implementation review and native validation boundary

> English | [简体中文](README.zh-Hans.md)

The revised iOS composer uses the same space policy as Web and Android: the narrow resting editor shows exactly Message, gives Send's width back to the field, and restores Send when editing or when an attachment is pending. The full controls still determine whether a layout is wide enough. One UITextView and the existing native controls remain in place.

**No new iOS build, native test run or screenshot was produced for this revision.** This work ran in sandboxd on Linux, without Xcode. The source received two independent static reviews; those reviews do not establish native focus, accessibility, layout or Liquid Glass behavior.

The prepared coverage consists of 10 geometry tests, 2 fixtures with UIHostingController and the production UITextView, and 1 opt-in hardware-keyboard journey. The latter requires its documented hardware keyboard, Full Keyboard Access and isolated server setup. No skipped or unexecuted test is counted as passing.

- [Static review, exact prepared invocation and limits](static-review.md)
- [Hashes of the seven iOS files](static-files.json)
- [Reconciliation with the feature and integrated main commits](../integration.json)
- [Historical iOS gallery from the earlier revision](../../ios/README.md)

The historical simulator images are retained for their original source revision only. They do not show or validate the new hidden Send and Message-placeholder behavior.

The [Android cross-review](android-cross-review.md) records the accepted-camera preparation gap found during source review. It is a contemporaneous observation; the current integration record and Android runtime receipt record its resolution.
