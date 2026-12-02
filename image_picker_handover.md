# Handover: media preselection in the image_picker fork

State as of 2026-12-02. Repo `Messagenius/packages`, branch `dev`, in sync with `origin/dev`.

## What it is

`ImagePicker.pickWithPreselection` opens the system gallery with earlier picks already checked. It returns each item's native ID (to pass back next time) plus metadata: MIME type, video duration, displayed size, byte size and an optional thumbnail.

The full API reference is [`packages/image_picker/image_picker/ai_memory/media_preselection.md`](packages/image_picker/image_picker/ai_memory/media_preselection.md). It covers result meanings, ID formats, platform support, the metadata table and the limitations. Read it first. This file covers only work state.

## Where it is

| Commit | Content |
|--------|---------|
| `4b34d5b6d3` | Preselection API across the four packages, tests, example button, docs |
| `aea184cd04` | Media type, duration, dimensions, file size and thumbnails on each `PickedMedia` |

| Package | Version | Key files |
|---------|---------|-----------|
| `image_picker_platform_interface` | 2.12.0 | `lib/src/types/{picked_media,picker_media_type,preselection_picker_options}.dart`. `getMediaWithPreselection` in `image_picker_platform.dart`, whose default falls back to a normal pick for web and desktop. |
| `image_picker` | 1.3.0 | `pickWithPreselection` in `lib/image_picker.dart`. Example button in `example/lib/main.dart`. |
| `image_picker_ios` | 0.8.14 | `ImagePickerPlugin.swift` (`pickWithPreselection`, `processPickerResults`), `PickedMediaMetadata.swift`, `pigeons/messages.dart` |
| `image_picker_android` | 0.8.14 | `ImagePickerDelegate.java` (`chooseWithPreselectionFromGallery`), `ImagePickerUtils.putPreselectedUris`, `PickedMediaReader.java`, `pigeons/messages.dart` |

## Verified at HEAD (`aea184cd04`) plus the uncommitted `limit: 1` change

| Check | Result |
|-------|--------|
| `flutter analyze` in the 4 packages | clean |
| `flutter test`: interface / image_picker / ios / android | 93 / 43 / 80 / 102 pass |
| Android Robolectric (`:image_picker_android:testDebugUnitTest`) | 121 pass |
| Android lint (`warningsAsErrors`) | clean |
| iOS `xcodebuild test` (Swift Testing + UI tests) | 128 pass |
| On-device acceptance tests | **Not run** on a device that supports preselection (see open items) |

## Running it locally

- **Dependencies don't resolve as committed.** `image_picker` needs interface `^2.12.0` and ios/android `^0.8.14`, and none of these are on pub.dev. Add a `pubspec_overrides.yaml` to each package before `flutter pub get`. These files are not gitignored, so don't commit them:
  ```yaml
  # image_picker/pubspec_overrides.yaml (ios/android need only the interface line)
  dependency_overrides:
    image_picker_android: {path: ../image_picker_android}
    image_picker_ios: {path: ../image_picker_ios}
    image_picker_platform_interface: {path: ../image_picker_platform_interface}
  ```
  For the Android example (needed by Gradle), use `{path: ..}` for `image_picker_android` and `{path: ../../image_picker_platform_interface}`.
- **Android unit tests:** run them from `image_picker_android/example/android`. `./gradlew` timed out downloading its distribution on this machine; the cached binary works: `~/.gradle/wrapper/dists/gradle-9.5.0-bin/*/gradle-9.5.0/bin/gradle :image_picker_android:testDebugUnitTest`.
- **iOS native tests:** first run `flutter build ios --config-only --simulator` in `image_picker_ios/example`. The `iPhone 16` destination fails here because it only has iOS 18; use `iPhone 17`. The build runs `pod install` and dirties `Flutter/*.xcconfig`, `project.pbxproj` and `Runner.xcscheme`, and adds a `Podfile`; revert them afterwards. `flutter pub get` in `image_picker/example` does the same to its ios/macos xcconfigs.
- **Pigeon:** regenerate with `dart run pigeon --input pigeons/messages.dart` (pigeon 27.3.2). The pub version names the Swift helper `messagesPigeonInternal`; the committed file uses `MessagesPigeonInternal`. Then run the repo formatter: `dart run script/tool/bin/flutter_plugin_tools.dart format --packages <pkg>`.
- **Robolectric** reports SDK extension version 0 at every SDK level, and `ShadowSystemProperties.override` can't change it. Tests stub it with `Mockito.mockStatic(SdkExtensions.class)`.

## Using it from an app

None of the four versions are published, so the app must override all four, for example:
```yaml
dependency_overrides:
  image_picker:
    git: {url: git@github.com:Messagenius/packages.git, ref: dev, path: packages/image_picker/image_picker}
  image_picker_platform_interface:
    git: {url: git@github.com:Messagenius/packages.git, ref: dev, path: packages/image_picker/image_picker_platform_interface}
  image_picker_ios:
    git: {url: git@github.com:Messagenius/packages.git, ref: dev, path: packages/image_picker/image_picker_ios}
  image_picker_android:
    git: {url: git@github.com:Messagenius/packages.git, ref: dev, path: packages/image_picker/image_picker_android}
```

## Decisions and why

- **Android gate is SDK Extension 15, not API 36.** Android's `api-versions.xml` lists `EXTRA_PICKER_PRE_SELECTION_URIS` for Android 11–15 at extension 15 (`30:15 … 35:15`), and for Android 16. The check is `SdkExtensions.getExtensionVersion(R) >= 15` in `ImagePickerUtils.putPreselectedUris`.
- **`limit` must be null or ≥ 1. A limit of 1 opens a single-selection picker and ignores `preselectedIds`**, but the result still carries the ID and all metadata:
  - androidx `PickMultipleVisualMedia` throws `"Max items must be higher than 1"`, so Android uses `PickVisualMedia` and skips `putPreselectedUris`.
  - PHPicker forbids `preselectedAssetIdentifiers` when `selectionLimit` is 1, so iOS skips the IDs and doesn't raise the limit.
  - The web and desktop fallback switches to the single-item platform methods.
- **Android always uses the photo picker** for this call (`usePhotoPicker: true`), whatever `useAndroidPhotoPicker` is set to.
- **Cancel returns `null`, and an empty confirm returns `[]`.** That lets apps keep or clear their stored selection. iOS can't tell the two apart and returns `null` for both.
- **On iOS, kept preselected items have `file == null`.** PHPicker gives an empty item provider for them. Apps reuse the file they stored for that ID; the example keeps an `id → XFile` map.
- **Android raises the picker limit to the preselected count** (capped at the system max). The picker throws if it gets more preselected URIs than its max, so the result can be larger than `limit`.
- **The platform default falls back to a normal pick.** Web, macOS, Windows and Linux need no code; they return null IDs.

## Open items

1. **No preselection-capable test yet.** The only Android test device, a Samsung SM-M115F on Android 12, is at SDK extension 5, so preselection can't work on it by design. Test on a device where `adb shell getprop build.version.extensions.r` reports ≥ 15. Any Android 16 emulator qualifies, as does a recent Pixel on 14/15. Then run the manual acceptance tests: pick, reopen preselected, deselect, all three types, cancel, empty confirm, kill and relaunch.
2. **Pending product decision: older Android devices** (below extension 15). The options were:
   - (1) An "add more" flow: the app shows the selection with remove buttons, the picker only adds, plus a `supportsPreselection` flag. Recommended: no permissions and no Play policy risk.
   - (2) A custom gallery such as `wechat_assets_picker`. Needs broad media permissions, which carry Google Play policy risk.
   - (3) Wait for Google Play system updates.

   No decision has been made yet.
3. ~~Re-run the iOS native tests and Android lint at HEAD.~~ Done, with the `limit: 1` change: both pass.
4. **The metadata and thumbnail code has no dedicated unit tests:** `PickedMediaReader.java` and `PickedMediaMetadata.swift`. The metadata commit only updated existing test call sites.
5. **IDs after an app restart.** The example keeps IDs in memory only, so the restart acceptance test needs persistence. Android content URIs may also need `takePersistableUriPermission` to keep preselecting after a restart; this is unverified.
6. **More preselected IDs than `limit`.** Both platforms raise the limit to the ID count (except at limit 1). Not tested on a device.
7. **A single Android video still goes through the image resizer.** When the photo picker returns one URI via `getData()`, no MIME type is read. This is existing behaviour shared with `pickMultipleMedia`.
8. **The original plan is gone.** `image_picker_plan.md`, previously at the repo root, is no longer in the repo. Its acceptance tests 4–5 still said "Android 16".
