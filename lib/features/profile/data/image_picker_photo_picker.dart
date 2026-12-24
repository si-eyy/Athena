import 'package:athena/features/profile/data/photo_picker.dart';
import 'package:athena/features/profile/data/profile_repository.dart';
import 'package:image_picker/image_picker.dart';

/// Picks from the phone's photos with the `image_picker` package.
class ImagePickerPhotoPicker implements PhotoPicker {
  ImagePickerPhotoPicker([ImagePicker? picker])
    : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  /// The longest side of the stored picture. The profile shows it at
  /// 75 px, so this stays sharp on 3x screens with room to spare.
  static const double maxSide = 512;
  static const int quality = 85;

  @override
  bool get available => true;

  @override
  Future<PickedPhoto?> pick() async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: maxSide,
      maxHeight: maxSide,
      imageQuality: quality,
      // No photo-library metadata (such as where it was taken).
      requestFullMetadata: false,
    );
    if (file == null) return null;
    // On phones the name can be empty; the path always ends in the type.
    final name = file.name.isNotEmpty ? file.name : file.path;
    final type = contentTypeFor(file.mimeType, name);
    if (type == null) throw UnsupportedPhoto(name);
    return PickedPhoto(await file.readAsBytes(), type);
  }

  /// The picture type from the picker, or from the file ending.
  static String? contentTypeFor(String? mimeType, String name) {
    if (mimeType != null && kAvatarTypes.containsKey(mimeType)) {
      return mimeType;
    }
    final dot = name.lastIndexOf('.');
    final ext = dot < 0 ? '' : name.substring(dot + 1).toLowerCase();
    return switch (ext) {
      'jpg' || 'jpeg' => 'image/jpeg',
      'png' => 'image/png',
      'webp' => 'image/webp',
      _ => null,
    };
  }
}

/// The chosen file is not a JPEG, PNG or WebP.
class UnsupportedPhoto implements Exception {
  const UnsupportedPhoto(this.name);

  final String name;

  @override
  String toString() => 'UnsupportedPhoto($name)';
}
