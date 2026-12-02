# Media preselection

`ImagePicker.pickWithPreselection` opens the gallery with items already selected and returns each picked file with its native ID.

```dart
final List<PickedMedia>? picked = await ImagePicker().pickWithPreselection(
  type: PickerMediaType.any, // image | video | any
  preselectedIds: previousIds,
  limit: 10, // null or >= 2
);
if (picked == null) return; // cancelled: keep the stored selection
final List<XFile> files = picked.map((PickedMedia m) => m.file ?? previousFilesById[m.id]).nonNulls.toList();
final List<String> ids = picked.map((PickedMedia m) => m.id).nonNulls.toList();
```

`maxWidth`, `maxHeight`, `imageQuality` and `requestFullMetadata` apply to images only, as in `pickMultipleMedia`.

## Result

- `null`: cancelled. Keep the stored selection.
- `[]`: confirmed with nothing selected. Clear the stored selection.
- `PickedMedia.file == null`: a preselected item the user kept, for which the platform returned no new file. Reuse the file stored under the same `id` (keep an `id → XFile` map of the last result).

| Platform | Cancel | Empty confirm | Kept preselected item |
|----------|--------|---------------|-----------------------|
| iOS | `null` (also swipe-dismiss) | `null` (indistinguishable from cancel) | `file: null` (Apple returns an empty item provider) |
| Android | `null` | `[]` | new file |
| Web, macOS, Windows, Linux | `null` (fallback picker returned nothing) | — | — |

## ID formats

| Platform | `PickedMedia.id` |
|----------|------------------|
| iOS | `PHAsset.localIdentifier` (from `PHPickerResult.assetIdentifier`) |
| Android | photo-picker `content://` URI |
| Web, macOS, Windows, Linux | `null` |

## Platform support

| Platform | Preselection | Native API |
|----------|--------------|------------|
| iOS 15+ | yes | `PHPickerConfiguration.preselectedAssetIdentifiers` |
| Android with SDK Extension 15+ (all Android 16, plus Android 11–15 with an updated photo picker) | yes | `MediaStore.EXTRA_PICKER_PRE_SELECTION_URIS` |
| Android below SDK Extension 15 | no, IDs are still returned | — |
| Web, macOS, Windows, Linux | no | falls back to a normal pick |

## How it flows

- `image_picker_platform_interface`: `ImagePickerPlatform.getMediaWithPreselection(PreselectionPickerOptions)`. The default implementation falls back to `getMultiImageWithOptions`, `getMultiVideoWithOptions` or `getMedia(allowMultiple: true)` and returns `id: null` (or `null` when nothing was picked), so web and desktop need no code.
- iOS: `pickWithPreselection` pigeon call. The PHPicker config gets the preselected IDs, and `processPickerResults` stores `assetIdentifier` per result, aligned by index with the copied file paths.
- Android: `pickWithPreselection` pigeon call. Always uses the photo picker (`PickMultipleVisualMedia`). The result goes through the normal media-result path; each path is paired with the URI it was copied from.

## Limitations

- No preselection on Android devices below SDK Extension 15 (check with `adb shell getprop build.version.extensions.r`), nor on web or desktop.
- On Android, if `preselectedIds` is longer than `limit`, the picker's max is raised to the number of IDs (capped at the system max, usually 100) so all of them open selected. The user can then reselect items, or select others, up to that count, so the result can be larger than `limit`. IDs past the system max are not preselected.
- On Android, lost-data recovery (`retrieveLostData`) returns paths without IDs.
- Android URIs may lose read permission after the app restarts. If reopening with stored IDs stops preselecting, take a persistable URI permission.
- The system picker runs out of process, so it can't be driven by `integration_test`. Use the example app's preselection button on a device.
