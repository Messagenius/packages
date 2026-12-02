// Copyright 2013 The Flutter Authors
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

/// The kind of media the picker shows in [ImagePickerPlatform.getMediaWithPreselection].
enum PickerMediaType {
  /// Static pictures only.
  image,

  /// Videos only.
  video,

  /// Both pictures and videos.
  any,
}
