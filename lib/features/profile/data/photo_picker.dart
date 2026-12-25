import 'dart:typed_data';

/// A picture the user chose for their profile, before it is cropped.
class PickedPhoto {
  const PickedPhoto(this.bytes, this.contentType);

  final Uint8List bytes;

  /// One of the keys of kAvatarTypes.
  final String contentType;
}

/// Lets the user choose a profile picture from their photos.
abstract interface class PhotoPicker {
  /// False where this build cannot pick photos.
  bool get available;

  /// Null when the user backs out.
  Future<PickedPhoto?> pick();
}

/// For builds that cannot pick photos: the upload button says so.
class NoPhotoPicker implements PhotoPicker {
  const NoPhotoPicker();

  @override
  bool get available => false;

  @override
  Future<PickedPhoto?> pick() async => null;
}
