// Copyright 2013 The Flutter Authors
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:flutter/foundation.dart';

import 'image_options.dart';
import 'picker_media_type.dart';

/// Specifies options for [ImagePickerPlatform.getMediaWithPreselection].
@immutable
class PreselectionPickerOptions {
  /// Creates an instance with the given options.
  const PreselectionPickerOptions({
    required this.type,
    this.imageOptions = const ImageOptions(),
    this.limit,
    this.preselectedIds = const <String>[],
    this.thumbnailMaxSize,
  });

  /// Creates an instance with the given options.
  ///
  /// Throws if limit or thumbnailMaxSize is lower than 1.
  PreselectionPickerOptions.createAndValidate({
    required this.type,
    this.imageOptions = const ImageOptions(),
    this.limit,
    this.preselectedIds = const <String>[],
    this.thumbnailMaxSize,
  }) {
    if (limit != null && limit! < 1) {
      throw ArgumentError.value(limit, 'limit', 'cannot be lower than 1');
    }
    if (thumbnailMaxSize != null && thumbnailMaxSize! < 1) {
      throw ArgumentError.value(thumbnailMaxSize, 'thumbnailMaxSize', 'must be positive');
    }
  }

  /// The kind of media to show.
  final PickerMediaType type;

  /// Options that will apply to images upon selection.
  final ImageOptions imageOptions;

  /// The maximum number of items to select.
  ///
  /// Default null value means no limit. A limit of 1 opens a single-selection
  /// picker, which ignores [preselectedIds].
  /// This value may be ignored by platforms that cannot support it.
  final int? limit;

  /// Native identifiers of items to show as already selected.
  ///
  /// Ignored by platforms that cannot preselect.
  final List<String> preselectedIds;

  /// The maximum width and height, in pixels, of the JPEG thumbnail made for
  /// each picked item. See [PickedMedia.thumbnailPath].
  ///
  /// Default null value means no thumbnails.
  /// This value may be ignored by platforms that cannot support it.
  final int? thumbnailMaxSize;
}
