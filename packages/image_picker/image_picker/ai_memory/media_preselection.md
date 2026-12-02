# Media preselection

`ImagePicker.pickWithPreselection` opens the gallery with items already selected and returns each picked file with its native ID.

```dart
final List<PickedMedia>? picked = await ImagePicker().pickWithPreselection(
  type: PickerMediaType.any, // image | video | any
  preselectedIds: previousIds,
  limit: 10, // null or >= 1; 1 opens a single-selection picker without preselection
  thumbnailMaxSize: 512, // null = no thumbnails
);
if (picked == null) return; // cancelled: keep the stored selection
final List<XFile> files = picked.map((PickedMedia m) => m.file ?? previousFilesById[m.id]).nonNulls.toList();
final List<String> ids = picked.map((PickedMedia m) => m.id).nonNulls.toList();
```

`maxWidth`, `maxHeight`, `imageQuality` and `requestFullMetadata` apply to images only, as in `pickMultipleMedia`.

## Metadata

Every field describes the returned `file`, so it is null whenever `file` is null, and null when the platform can't read it. Reading a value or making a thumbnail never fails the pick.

| Field | Meaning | iOS | Android |
|-------|---------|-----|---------|
| `mimeType` | e.g. `image/jpeg`, `video/mp4`; `isVideo` derives from it | file extension (`UTType`) | `ContentResolver.getType`, else file extension |
| `duration` | videos only | `AVURLAsset` | `MediaMetadataRetriever` |
| `width`, `height` | pixels as displayed (rotation applied); `aspectRatio` = width / height | ImageIO properties + EXIF orientation; video track `naturalSize` × `preferredTransform` | bitmap bounds + EXIF orientation; `MediaMetadataRetriever` size + rotation |
| `fileSize` | bytes of `file` | file attributes | `File.length()` |
| `thumbnailPath` | JPEG (quality 80), longest side ≤ `thumbnailMaxSize`, in the picker's temp folder; only when `thumbnailMaxSize` is set | made from the file (ImageIO / `AVAssetImageGenerator`); no photo-library permission | system thumbnail (`ContentResolver.loadThumbnail`, API 29+), else made from the file |

Web, macOS, Windows and Linux (fallback): only `mimeType`, from `XFile.mimeType` (set on web, null on desktop).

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

- `limit: 1` opens a single-selection picker (Android `PickVisualMedia`, iOS `selectionLimit = 1`) and ignores `preselectedIds`: neither system picker can preselect in single selection, and iOS throws if asked to. The result is still one `PickedMedia` with its `id` and all metadata. The web and desktop fallback uses `getImageFromSource`, `getVideo` or `getMedia(allowMultiple: false)`.
- No preselection on Android devices below SDK Extension 15 (check with `adb shell getprop build.version.extensions.r`), nor on web or desktop.
- On Android, if `preselectedIds` is longer than `limit`, the picker's max is raised to the number of IDs (capped at the system max, usually 100) so all of them open selected. The user can then reselect items, or select others, up to that count, so the result can be larger than `limit`. IDs past the system max are not preselected.
- iOS thumbnails are generated from the saved file, not taken from Photos' cache, because that needs photo-library permission.
- On Android, lost-data recovery (`retrieveLostData`) returns paths without IDs.
- Android URIs may lose read permission after the app restarts. If reopening with stored IDs stops preselecting, take a persistable URI permission.
- The system picker runs out of process, so it can't be driven by `integration_test`. Use the example app's preselection button on a device.
