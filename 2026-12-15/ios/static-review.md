# PR 110 iOS static review

English | [简体中文](static-review.zh-Hans.md)

Status: source review completed in sandboxd. No iOS build, native unit/UI test, simulator run, or iOS screenshot was executed or produced. The Linux sandbox has no Xcode or Swift compiler. This receipt is not native runtime evidence.

Source base: d492c6523ee2e99b7775d55b2ed1b7b2cce789a4, branch feat/compact-composer. The accompanying static-files.json hashes the seven modified/new iOS files before root integration.

## Design reviewed

- AdaptiveComposer retains one ComposerLayout and one native MessageInput/UITextView. The layout has four fixed children: leading controls, editor, microphone, Send. The only direct production ComposerLayout call has all four children; the integration fixture uses the same AdaptiveComposer.
- Narrow/wide admission includes the measured Send width and its normal gap. Compact layout gives that space to the editor; removing Send cannot change the admission boundary and cause alternating wide/narrow layout.
- One observed geometry owner controls the compact placeholder, native one-line ink mask, Send drawing/interaction/accessibility, and placement. Compact placeholder is exactly Message. Expanded and wide contexts retain their existing hint.
- Hidden Send keeps its natural measurement and occupies no layout slot. It is transparent, disabled, excluded from hit testing, and hidden from accessibility. Initial unknown geometry remains expanded until control measurements are available.
- Microphone and Send share the trailing FocusState, so native keyboard navigation through the microphone keeps the editor row expanded after UITextView ends editing. The native text binding, selection and marked-text update logic is unchanged.
- Attachment visibility is based on model.files, model.preparingFiles, model.agent.media, camera.phase == .preparing, and voice.phase == .finishing. Existing retry entries stay in files. Permission prompts and active recording alone are not attachments.

## Prepared tests (not executed)

ComposerLayoutTests has 10 tests, including reclaimed width, unchanged full-control admission boundary, attachment/removal behavior, and exceptionally narrow fallback.

AdaptiveComposerTests adds 2 real UIHostingController/UITextView fixtures. They check actual editor identity, selection, marked-text composition, width changes, explicit compact masking, Send enabled environment, attachment removal, and contextual hints. Each fixture restores the prior key window and ends editing on teardown; no global preferences are changed.

ComposerUITests adds 1 native keyboard journey using actual Tab events from editor through microphone to Send, and Space activation. It checks collapsed Send is absent from accessibility and activation posts the draft. This test is explicitly opt-in because it needs an isolated iOS 26+ simulator with a hardware keyboard, Full Keyboard Access, and the existing real-server fixture. It is skipped before launching the app unless the FERRY_UI_COMPOSER_KEYBOARD build setting is 1. The test restores device orientation.

The standard .github/workflows/ci.yml iOS job selects Xcode 26.6 on macos-26, uses the iPhone 17 Pro simulator, and runs only FerryTests. No test plan or shared xcscheme is checked into this repository. This change does not modify CI or require keyboard settings for the standard unit-test job.

A prepared macOS-only invocation is:

```sh
xcodebuild test \
  -project ios/Ferry/Ferry.xcodeproj \
  -scheme Ferry \
  -derivedDataPath /tmp/ferry-pr110-ios.noindex \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro,OS=latest' \
  -only-testing:FerryUITests/ComposerUITests \
  FERRY_UI_COMPOSER_KEYBOARD=1 \
  FERRY_UI_SERVER='<isolated fixture URL>' \
  FERRY_UI_PASSWORD='<fixture password>'
```

The simulator hardware keyboard and Full Keyboard Access must already be enabled. The command was not run here.

## Static checks and limits

- Inspected production sources and the two new test files for Swift type/isolation, view identity, measurement feedback, canonical attachment state, focus, and cleanup. No clear compile/type-isolation issue identified by source review; compilation remains unverified.
- The changed UI test property list parses as XML/plist with Python plistlib. Changed/new iOS files have final newlines and no trailing whitespace. The wrapper diff --check produced no findings.
- Apple's public XCUIAutomation DocC metadata declares iOS support for both typeKey overloads and hasFocus, introduced with Xcode 16.3; all local iOS targets use deployment target 26.0 and CI selects Xcode 26.6. This checks documented availability, not compilation or focus behavior.
- Native SwiftUI focus sequencing, real Full Keyboard Access behavior, accessibility output, Liquid Glass appearance, and simulator layout remain pending native execution. No previous PR test results or screenshots are reused as evidence for these changes.

API metadata read through sandboxd:

- https://developer.apple.com/tutorials/data/documentation/xcuiautomation/xcuielement/typekey(_:modifierflags:)-6gaoi.json
- https://developer.apple.com/tutorials/data/documentation/xcuiautomation/xcuielement/typekey(_:modifierflags:)-9ubn.json
- https://developer.apple.com/tutorials/data/documentation/xcuiautomation/xcuielementattributes/hasfocus.json
