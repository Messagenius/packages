// Copyright 2013 The Flutter Authors
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker_platform_interface/src/types/types.dart';

void main() {
  group('PreselectionPickerOptions', () {
    test('createAndValidate does not throw for null limit', () {
      expect(
        () => PreselectionPickerOptions.createAndValidate(type: PickerMediaType.image),
        returnsNormally,
      );
    });

    test('createAndValidate does not throw for limit 2', () {
      expect(
        () => PreselectionPickerOptions.createAndValidate(type: PickerMediaType.image, limit: 2),
        returnsNormally,
      );
    });

    test('createAndValidate throws for limit 1', () {
      expect(
        () => PreselectionPickerOptions.createAndValidate(type: PickerMediaType.image, limit: 1),
        throwsA(
          isA<ArgumentError>()
              .having((ArgumentError error) => error.name, 'name', 'limit')
              .having((ArgumentError error) => error.message, 'message', 'cannot be lower than 2'),
        ),
      );
    });

    test('preselectedIds defaults to empty', () {
      expect(
        PreselectionPickerOptions.createAndValidate(type: PickerMediaType.any).preselectedIds,
        isEmpty,
      );
    });
  });
}
