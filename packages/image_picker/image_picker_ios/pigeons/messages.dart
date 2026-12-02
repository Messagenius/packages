// Copyright 2013 The Flutter Authors
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/src/messages.g.dart',
    swiftOut: 'ios/image_picker_ios/Sources/image_picker_ios/messages.g.swift',
    swiftOptions: SwiftOptions(fileSpecificClassNameComponent: 'Messages'),
    copyrightHeader: 'pigeons/copyright.txt',
  ),
)
class MaxSize {
  MaxSize(this.width, this.height);
  double? width;
  double? height;
}

class MediaSelectionOptions {
  MediaSelectionOptions({
    required this.maxSize,
    this.imageQuality,
    required this.requestFullMetadata,
    required this.allowMultiple,
    this.limit,
  });

  MaxSize maxSize;
  int? imageQuality;
  bool requestFullMetadata;
  bool allowMultiple;
  int? limit;
}

// Corresponds to `CameraDevice` from the platform interface package.
enum SourceCamera { rear, front }

// Corresponds to `ImageSource` from the platform interface package.
enum SourceType { camera, gallery }

class SourceSpecification {
  SourceSpecification(this.type, this.camera);
  SourceType type;
  SourceCamera camera;
}

class PickedMediaResult {
  PickedMediaResult(
    this.path,
    this.id,
    this.mimeType,
    this.durationMs,
    this.width,
    this.height,
    this.fileSize,
    this.thumbnailPath,
  );

  /// The saved file path, or null for a kept preselected item, whose item
  /// provider PHPicker always returns empty.
  String? path;

  /// The PHAsset local identifier, if available.
  String? id;

  /// The MIME type of the saved file.
  String? mimeType;

  /// The video length in milliseconds, or null for images.
  int? durationMs;

  /// The displayed width of the saved file in pixels, with rotation applied.
  int? width;

  /// The displayed height of the saved file in pixels, with rotation applied.
  int? height;

  /// The size of the saved file in bytes.
  int? fileSize;

  /// The path of a JPEG thumbnail, if one was requested.
  String? thumbnailPath;
}

@HostApi()
abstract class ImagePickerApi {
  @async
  String? pickImage(
    SourceSpecification source,
    MaxSize maxSize,
    int? imageQuality,
    bool requestFullMetadata,
  );
  @async
  List<String> pickMultiImage(
    MaxSize maxSize,
    int? imageQuality,
    bool requestFullMetadata,
    int? limit,
  );
  @async
  String? pickVideo(SourceSpecification source, int? maxDurationSeconds);
  @async
  List<String> pickMultiVideo(int? maxDurationSeconds, int? limit);

  /// Selects images and videos and returns their paths.
  @async
  List<String> pickMedia(MediaSelectionOptions mediaSelectionOptions);

  /// Selects media with the given asset identifiers preselected and returns
  /// each picked path with its asset identifier and metadata, or null if
  /// cancelled. A JPEG thumbnail no larger than [thumbnailMaxSize] is made for
  /// each item when it is not null.
  @async
  List<PickedMediaResult>? pickWithPreselection(
    MediaSelectionOptions options,
    bool includeImages,
    bool includeVideo,
    List<String> preselectedIds,
    int? thumbnailMaxSize,
  );
}
