import 'dart:typed_data';

import 'package:athena/features/profile/data/image_picker_photo_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';

/// Records what the app asked the picker for and hands back [file].
class _Picker extends ImagePicker {
  _Picker(this.file);

  final XFile? file;
  ImageSource? source;
  double? maxWidth;
  double? maxHeight;
  int? imageQuality;
  bool? fullMetadata;

  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async {
    this.source = source;
    this.maxWidth = maxWidth;
    this.maxHeight = maxHeight;
    this.imageQuality = imageQuality;
    fullMetadata = requestFullMetadata;
    return file;
  }
}

void main() {
  final bytes = Uint8List.fromList([1, 2, 3]);

  test('asks the gallery for a small picture without metadata', () async {
    final picker = _Picker(XFile.fromData(bytes, path: '/tmp/picked/me.jpg'));
    final photo = await ImagePickerPhotoPicker(picker).pick();
    expect(picker.source, ImageSource.gallery);
    expect(picker.maxWidth, ImagePickerPhotoPicker.maxSide);
    expect(picker.maxHeight, ImagePickerPhotoPicker.maxSide);
    expect(picker.imageQuality, ImagePickerPhotoPicker.quality);
    expect(picker.fullMetadata, isFalse);
    expect(photo!.contentType, 'image/jpeg');
    expect(photo.bytes, bytes);
  });

  test('backing out gives null', () async {
    expect(await ImagePickerPhotoPicker(_Picker(null)).pick(), isNull);
  });

  test('other picture types are turned away', () async {
    final picker = _Picker(XFile.fromData(bytes, path: '/tmp/picked/me.heic'));
    await expectLater(
      ImagePickerPhotoPicker(picker).pick(),
      throwsA(isA<UnsupportedPhoto>()),
    );
  });

  test('the type comes from the picker, else from the file ending', () {
    String? type(String? mime, String name) =>
        ImagePickerPhotoPicker.contentTypeFor(mime, name);
    expect(type('image/png', 'x'), 'image/png');
    expect(type(null, 'IMG_1.JPEG'), 'image/jpeg');
    expect(type(null, 'a.webp'), 'image/webp');
    expect(type('image/heic', 'a.heic'), isNull);
    expect(type(null, 'noending'), isNull);
  });
}
