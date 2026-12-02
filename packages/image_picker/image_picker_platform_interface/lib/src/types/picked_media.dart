// Copyright 2013 The Flutter Authors
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:cross_file/cross_file.dart';
import 'package:flutter/foundation.dart';

/// A file picked by [ImagePickerPlatform.getMediaWithPreselection], paired with
/// the native identifier that can be passed back to preselect it.
@immutable
class PickedMedia {
  /// Creates a picked media item.
  const PickedMedia({required this.file, this.id});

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
}
