import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

/// Wraps `image_picker` so callers depend on `pickImageBytes` rather than the
/// plugin directly, which keeps the capture flow testable.
class ImagePickerService {
  ImagePickerService([ImagePicker? picker]) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  /// Opens the gallery (or camera when [fromCamera] is true) and returns the
  /// chosen image's bytes, or null if the user cancelled.
  Future<Uint8List?> pickImageBytes({bool fromCamera = false}) async {
    final file = await _picker.pickImage(
      source: fromCamera ? ImageSource.camera : ImageSource.gallery,
    );
    if (file == null) return null;
    return file.readAsBytes();
  }
}
