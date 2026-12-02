// Copyright 2013 The Flutter Authors
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';

void main() {
  group('ImagePickerPlatform', () {
    test('supportsImageSource defaults to true for original values', () async {
      final ImagePickerPlatform implementation = FakeImagePickerPlatform();

      expect(implementation.supportsImageSource(ImageSource.camera), true);
      expect(implementation.supportsImageSource(ImageSource.gallery), true);
    });
  });

  group('CameraDelegatingImagePickerPlatform', () {
    test('supportsImageSource returns false for camera when there is no delegate', () async {
      final implementation = FakeCameraDelegatingImagePickerPlatform();

      expect(implementation.supportsImageSource(ImageSource.camera), false);
    });

    test('supportsImageSource returns true for camera when there is a delegate', () async {
      final implementation = FakeCameraDelegatingImagePickerPlatform();
      implementation.cameraDelegate = FakeCameraDelegate();

      expect(implementation.supportsImageSource(ImageSource.camera), true);
    });

    test('getImageFromSource for camera throws if delegate is not set', () async {
      final implementation = FakeCameraDelegatingImagePickerPlatform();

      await expectLater(
        implementation.getImageFromSource(source: ImageSource.camera),
        throwsStateError,
      );
    });

    test('getVideo for camera throws if delegate is not set', () async {
      final implementation = FakeCameraDelegatingImagePickerPlatform();

      await expectLater(implementation.getVideo(source: ImageSource.camera), throwsStateError);
    });

    test('getImageFromSource for camera calls delegate if set', () async {
      const fakePath = '/tmp/foo';
      final implementation = FakeCameraDelegatingImagePickerPlatform();
      implementation.cameraDelegate = FakeCameraDelegate(result: XFile(fakePath));

      expect((await implementation.getImageFromSource(source: ImageSource.camera))!.path, fakePath);
    });

    test('getVideo for camera calls delegate if set', () async {
      const fakePath = '/tmp/foo';
      final implementation = FakeCameraDelegatingImagePickerPlatform();
      implementation.cameraDelegate = FakeCameraDelegate(result: XFile(fakePath));

      expect((await implementation.getVideo(source: ImageSource.camera))!.path, fakePath);
    });
  });

  test('Default implementation of getMultiVideoWithOptions should throw '
      'unimplemented error', () {
    final implementation = FakeCameraDelegatingImagePickerPlatform();

    expect(() => implementation.getMultiVideoWithOptions(), throwsUnimplementedError);
  });

  group('getMediaWithPreselection default implementation', () {
    const imageOptions = ImageOptions(maxWidth: 10, imageQuality: 50);

    test('image falls back to getMultiImageWithOptions', () async {
      final implementation = FakeFallbackImagePickerPlatform(<XFile>[XFile('/a.jpg')]);

      final List<PickedMedia>? result = await implementation.getMediaWithPreselection(
        options: const PreselectionPickerOptions(
          type: PickerMediaType.image,
          imageOptions: imageOptions,
          limit: 3,
          preselectedIds: <String>['x'],
        ),
      );

      expect(implementation.calls, <String>['getMultiImageWithOptions']);
      final options = implementation.lastOptions! as MultiImagePickerOptions;
      expect(options.imageOptions, imageOptions);
      expect(options.limit, 3);
      expect(result!.single.file!.path, '/a.jpg');
      expect(result.single.id, isNull);
    });

    test('video falls back to getMultiVideoWithOptions', () async {
      final implementation = FakeFallbackImagePickerPlatform(<XFile>[XFile('/a.mp4')]);

      final List<PickedMedia>? result = await implementation.getMediaWithPreselection(
        options: const PreselectionPickerOptions(type: PickerMediaType.video, limit: 3),
      );

      expect(implementation.calls, <String>['getMultiVideoWithOptions']);
      expect((implementation.lastOptions! as MultiVideoPickerOptions).limit, 3);
      expect(result!.single.file!.path, '/a.mp4');
      expect(result.single.id, isNull);
    });

    test('any falls back to getMedia with allowMultiple', () async {
      final implementation = FakeFallbackImagePickerPlatform(<XFile>[
        XFile('/a.jpg'),
        XFile('/b.mp4'),
      ]);

      final List<PickedMedia>? result = await implementation.getMediaWithPreselection(
        options: const PreselectionPickerOptions(
          type: PickerMediaType.any,
          imageOptions: imageOptions,
          limit: 3,
        ),
      );

      expect(implementation.calls, <String>['getMedia']);
      final options = implementation.lastOptions! as MediaOptions;
      expect(options.allowMultiple, isTrue);
      expect(options.imageOptions, imageOptions);
      expect(options.limit, 3);
      expect(result!.map((PickedMedia m) => m.file!.path), <String>['/a.jpg', '/b.mp4']);
      expect(result.map((PickedMedia m) => m.id), <String?>[null, null]);
    });

    test('returns null when nothing is picked', () async {
      final implementation = FakeFallbackImagePickerPlatform(<XFile>[]);

      expect(
        await implementation.getMediaWithPreselection(
          options: const PreselectionPickerOptions(type: PickerMediaType.any),
        ),
        isNull,
      );
    });
  });
}

class FakeImagePickerPlatform extends ImagePickerPlatform {}

class FakeFallbackImagePickerPlatform extends ImagePickerPlatform {
  FakeFallbackImagePickerPlatform(this.files);

  final List<XFile> files;
  final List<String> calls = <String>[];
  Object? lastOptions;

  @override
  Future<List<XFile>> getMultiImageWithOptions({
    MultiImagePickerOptions options = const MultiImagePickerOptions(),
  }) async {
    calls.add('getMultiImageWithOptions');
    lastOptions = options;
    return files;
  }

  @override
  Future<List<XFile>> getMultiVideoWithOptions({
    MultiVideoPickerOptions options = const MultiVideoPickerOptions(),
  }) async {
    calls.add('getMultiVideoWithOptions');
    lastOptions = options;
    return files;
  }

  @override
  Future<List<XFile>> getMedia({required MediaOptions options}) async {
    calls.add('getMedia');
    lastOptions = options;
    return files;
  }
}

class FakeCameraDelegatingImagePickerPlatform extends CameraDelegatingImagePickerPlatform {}

class FakeCameraDelegate extends ImagePickerCameraDelegate {
  FakeCameraDelegate({this.result});

  XFile? result;

  @override
  Future<XFile?> takePhoto({
    ImagePickerCameraDelegateOptions options = const ImagePickerCameraDelegateOptions(),
  }) async {
    return result;
  }

  @override
  Future<XFile?> takeVideo({
    ImagePickerCameraDelegateOptions options = const ImagePickerCameraDelegateOptions(),
  }) async {
    return result;
  }
}
