# Android — more room in the compact composer

English | [简体中文](README.zh-Hans.md)

The resting narrow composer gives **48 px back to the native editor** when Send is hidden: its allocated width is **116 px without an attachment, versus 68 px with Send visible** in the same 360dp compact row. Focusing the editor restores the full writing row and Send. Any queued or preparing attachment keeps Send available; the ordinary wide layout keeps its inline editor and Send.

These are **12 unmodified native component captures**: two genuine upstream Before images and ten current After images. The Before/After comparison pairs only the empty, unfocused 360dp state in Light and Dark. The remaining After images demonstrate the current draft, expanded, attachment and wide states; they are not paired with the old three-line draft gallery.

## Exact sources and renderer

| Role | Source |
|---|---|
| Before, unchanged upstream | [max1874/ferry `ce377d0795f7665b83c8f5d5a668a06484d04855`](https://github.com/max1874/ferry/commit/ce377d0795f7665b83c8f5d5a668a06484d04855) |
| Current PR source reference | [Xalalau/ferry `4f20a83d24e1f2431dc0c18f1fadb602a4c037d6`](https://github.com/Xalalau/ferry/commit/4f20a83d24e1f2431dc0c18f1fadb602a4c037d6) |
| After captures and current Android execution | Integrated main [Xalalau/ferry `44a6d65211e77ddb7fd670b84a3da77fa3a18732`](https://github.com/Xalalau/ferry/commit/44a6d65211e77ddb7fd670b84a3da77fa3a18732), Android tree `76a97042a5d740a6107142c5fbe8979df49b86f8` |

The After evidence validates the integrated main source above. The PR's complete Android tree is `e2fbb1e52deb36045fa1110b2c970f430ae79766`; the two full Android trees are not presented as identical.

The renderer is **Robolectric 4.18.1 / Android SDK 36 / Native Graphics**, running the production Compose `Composer` with the real native `EditText`. The host uses `w1000dp-h1400dp-mdpi`, normal font scale 1, and explicit Light/Dark themes. At mdpi these captures have one pixel per dp. The composer itself is 360dp or 800dp wide. These are captures of the composer subtree, including its existing explanatory footer and any queued-file panel, not whole-app, emulator-screen or physical-device screenshots. PNG pixels were not edited, reconstructed or resized.

The two Before PNGs come from the preserved [upstream capture run](https://github.com/Xalalau/ferry/actions/runs/48982512378). [Baseline equivalence](baseline-equivalence.json) records their exact hashes, source, fixture and matching empty-state inputs. Their historical run does not stand in for current tests or an old candidate APK.

## Where the space goes

[Native editor measurements](after/android-composer-measurements.json) record the same values in Light and Dark: 18 px text at font scale 1, an empty unfocused compact editor, and a one-line viewport. The editor widths below include its existing native insets.

| Current compact state, 360dp | Light editor width | Dark editor width | Send |
|---|---:|---:|---|
| No attachment | 116 px | 116 px | Hidden; no reserved slot |
| Attachment queued | 68 px | 68 px | Visible |
| Space recovered without Send | **48 px** | **48 px** | The actual button width |

The width gain is within the compact row. The expanded editor deliberately uses the full available writing row; the compact field is not claimed to be wider than that expanded field. Full-control measurement still includes Send when deciding whether the layout is narrow or wide, so reclaiming its width cannot cause an alternating layout.

The complete captured subtree dimensions, read from the PNG headers, are:

| Scene | Light capture | Dark capture | Included state |
|---|---:|---:|---|
| Before, empty and unfocused | 360 × 160 px | 360 × 160 px | Upstream writing row and controls |
| After, empty and collapsed | 360 × 104 px | 360 × 104 px | One compact control row |
| After, collapsed draft | 360 × 104 px | 360 × 104 px | Existing draft shown through a one-line viewport |
| After, expanded draft | 360 × 181 px | 360 × 181 px | The current two-line draft and controls below |
| After, attachment | 360 × 222 px | 360 × 222 px | Queued-file panel plus compact control row |
| After, wide | 800 × 104 px | 800 × 104 px | Inline editor and visible Send |

The matching empty-state pair returns **56 px of vertical space** to the conversation: 160 − 104 px. These are complete capture heights, including the footer, not separately measured editor heights. The 181 px expanded scene contains the current two-line draft; the 222 px attachment scene includes the queue. Neither is compared with an old draft scene or described as a larger empty composer.

## Empty resting state — genuine Before and current After

| Theme | Before: unchanged upstream, 360dp | After: current compact state, 360dp |
|---|---|---|
| Light | ![Light upstream empty composer, Send visible](before/android-compact-composer-narrow-idle-light.png) | ![Light compact empty composer, Message and no Send slot](after/android-composer-compact-light.png) |
| Dark | ![Dark upstream empty composer, Send visible](before/android-compact-composer-narrow-idle-dark.png) | ![Dark compact empty composer, Message and no Send slot](after/android-composer-compact-dark.png) |

The current compact hint is literally `Message`. The attachment, expiry, camera and voice controls remain available with the existing native typography and spacing.

## Current state sequence

| State | Light | Dark |
|---|---|---|
| Collapsed draft — same draft, one-line preview, Send hidden | ![Light collapsed draft](after/android-composer-compact-draft-light.png) | ![Dark collapsed draft](after/android-composer-compact-draft-dark.png) |
| Expanded — focusing restores the writing row and Send | ![Light expanded draft with Send](after/android-composer-expanded-light.png) | ![Dark expanded draft with Send](after/android-composer-expanded-dark.png) |
| Attachment — Send returns without requiring editor focus | ![Light queued attachment and visible Send](after/android-composer-attachment-light.png) | ![Dark queued attachment and visible Send](after/android-composer-attachment-dark.png) |
| Wide — existing inline layout keeps Send available | ![Light wide composer with Send](after/android-composer-wide-light.png) | ![Dark wide composer with Send](after/android-composer-wide-dark.png) |

At 360dp with an attachment, the native hint is still exactly `Message`, but the 68 px editor allocation visibly clips it to **`Mess`** in these captures. The existing font and native insets are preserved. This is the actual rendered result, not a different placeholder or an edited image. Expanded and wide modes retain their existing contextual hints; the wide example above contains a draft.

[Original capture hashes and dimensions](images.json) preserve all 12 displayed PNGs.

## Executed checks and limits

The current integrated-main Android suite completed **405 tests, with 0 failures, 0 errors and 0 skips**, as confirmed from its XML reports. The [final validation receipt](receipts/android-final-validation.json) records source and execution provenance. Release lint and APK assembly also passed. Lint records **0 Error/Fatal findings, 42 warnings and 2 hints**; its findings are preserved separately from the passing unit suite and component captures.

The signed review APK was checked independently: package/version metadata, a non-debuggable Release manifest, APK Signature Scheme v2, 16 KiB-aware ZIP alignment and SHA-256 all match the final receipt. All 194 Android source inputs match the pinned main before and after the build. The temporary signing key was removed. The APK is a review build and is not included in this public evidence branch.

The [keyboard trace](receipts/android-composer-keyboard.json) records actual Tab traversal through a leading control, Camera, Voice and Send. The native editor is unfocused throughout that traversal, the draft stays unchanged, and Enter produces exactly one confirmed send followed by an empty draft. The suite also covers width recovery, the stable full-control layout boundary, attachment/preparation/removal, retry, pointer press and cancellation, draft/selection/IME continuity and both themes.

The captures and tests validate this native component configuration. They do not establish physical-device acceptance, every keyboard or accessibility setup, or new iOS execution. The separate [current review](../README.md) records the other platforms and final artifact status.
