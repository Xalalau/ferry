# PR 110 Android cross-review (read-only)

English | [简体中文](android-cross-review.zh-Hans.md)

No Android source was changed by the iOS reviewer. No Android tests or builds were executed by this reviewer. Runtime validation belongs to the Android owner/root build receipts.

## Source observations

- AdaptiveComposerLayout measures the same four children on each layout pass. Narrow/wide admission includes Send even when it is not placed; compact placement returns that exact width to the real EditText.
- Send is omitted from placement, rather than drawn transparently over recovered writing space. The prepared test inspects layoutInfo.isPlaced and actual editor width. The Android owner separately checked Compose 1.12.1 source for accessibility and focus exclusion of unplaced nodes.
- FerryApp Composer keeps expansion while the native editor, leading control group, Camera/Voice group, or Send has focus, and during a Send press. Prepared tests use actual Tab navigation through Camera, Voice and Send, and touch down/cancel/up to cover blur without activation loss.
- MessageInput keeps one native EditText and retains the existing draft/selection/IME update rules. The compact-only Message hint and one-line preview are explicit state; expanded/wide contextual hints remain.
- Files, Photos, paste and drop preparation use the same preparingFile state and ready queue. Retry remains in files. Agent media is included.
- finishVoice completes synchronously, appends files, then clears voice; there is no separately observable asynchronous finishing interval.

## Finding sent to Android owner and root

FerryViewModel.cameraResult accepts a successful result, detaches camera output, sets private camera to null, and starts snapshot in withContext(ioDispatcher). cameraTicket remains set while files, preparingFile and agent.media remain empty. A collapsed unfocused composer therefore hides Send during accepted-camera-output preparation, despite the pending-preparation contract and the corresponding iOS camera.phase == .preparing handling.

Counting every cameraTicket would also count active external capture, which is a different state. A canonical signal for accepted camera output being prepared is the narrow correction. The existing finishCameraIfReady and discardCamera transitions should clear that signal. This finding is pending owner resolution as of this receipt; it is not a claim about a failed executed test.
