// Copyright 2013 The Flutter Authors
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:cross_file/cross_file.dart';
import 'package:flutter/foundation.dart';

/// A file picked by [ImagePickerPlatform.getMediaWithPreselection], paired with
/// the native identifier that can be passed back to preselect it, and the
/// file's metadata.
///
/// Metadata fields are null when the platform can't provide them, and always
/// null when [file] is null.
@immutable
class PickedMedia {
  /// Creates a picked media item.
  const PickedMedia({
    required this.file,
    this.id,
    this.mimeType,
    this.duration,
    this.width,
    this.height,
    this.fileSize,
    this.thumbnailPath,
  });

  /// The picked file, or null for a preselected item the user kept when the
  /// platform returns no new file for it (iOS). Reuse the file from the
  /// earlier pick that returned the same [id].
  final XFile? file;

  /// The native identifier of the picked item, or null when the platform
  /// can't provide one.
  ///
  /// iOS: the `PHAsset` local identifier. Android: the photo picker
  /// `content://` URI.
  final String? id;

  /// The MIME type of [file], such as `image/jpeg` or `video/mp4`.
  final String? mimeType;

  /// The length of the video, or null for images.
  final Duration? duration;

  /// The width of [file] in pixels as displayed, with rotation applied.
  final int? width;

  /// The height of [file] in pixels as displayed, with rotation applied.
  final int? height;

  /// The size of [file] in bytes.
  final int? fileSize;

  /// The path of a JPEG thumbnail of the item, no larger than
  /// [PreselectionPickerOptions.thumbnailMaxSize] on its longest side.
  ///
  /// Null when no thumbnail size was requested.
  final String? thumbnailPath;

  /// Whether the item is a video, or null when [mimeType] is unknown.
  bool? get isVideo => mimeType?.startsWith('video/');

  /// [width] divided by [height], or null when either is unknown.
  double? get aspectRatio =>
      width == null || height == null || height == 0 ? null : width! / height!;
}
