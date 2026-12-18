import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import 'diagnosis_rules.dart';

/// Result returned after prompting the farmer to capture or pick a leaf photo.
@immutable
sealed class PickImageOutcome {
  const PickImageOutcome();
}

final class PickImageSuccess extends PickImageOutcome {
  const PickImageSuccess({
    required this.bytes,
    required this.mimeType,
    required this.fileExtension,
  });

  final Uint8List bytes;
  final String mimeType;
  final String fileExtension;
}

final class PickImageCancelled extends PickImageOutcome {
  const PickImageCancelled();
}

final class PickImagePermissionDenied extends PickImageOutcome {
  const PickImagePermissionDenied({this.code});

  final String? code;
}

final class PickImageFailure extends PickImageOutcome {
  const PickImageFailure({this.detail});

  final String? detail;
}

/// Abstract media acquisition service for Crop Doctor leaf capture.
abstract interface class ImagePickerService {
  Future<PickImageOutcome> pickLeafPhoto({required bool fromCamera});
}

/// Production implementation backed by `image_picker` with resizing & compression.
class DeviceImagePickerService implements ImagePickerService {
  DeviceImagePickerService({ImagePicker? picker})
    : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<PickImageOutcome> pickLeafPhoto({required bool fromCamera}) async {
    try {
      final picked = await _picker.pickImage(
        source: fromCamera ? ImageSource.camera : ImageSource.gallery,
        maxWidth: DiagnosisRules.pickMaxDimension,
        maxHeight: DiagnosisRules.pickMaxDimension,
        imageQuality: DiagnosisRules.pickImageQuality,
        preferredCameraDevice: CameraDevice.rear,
      );
      if (picked == null) {
        return const PickImageCancelled();
      }

      final bytes = await picked.readAsBytes();
      if (bytes.isEmpty) {
        return const PickImageFailure(detail: 'Empty image file selected');
      }

      final (mimeType, ext) = _resolveImageFormat(picked.path, picked.mimeType);
      return PickImageSuccess(
        bytes: bytes,
        mimeType: mimeType,
        fileExtension: ext,
      );
    } on PlatformException catch (e) {
      final lowerCode = e.code.toLowerCase();
      if (lowerCode.contains('denied') ||
          lowerCode.contains('permission') ||
          lowerCode.contains('camera_access') ||
          lowerCode.contains('photo_access')) {
        return PickImagePermissionDenied(code: e.code);
      }
      return PickImageFailure(detail: e.message ?? e.code);
    } catch (e) {
      return PickImageFailure(detail: e.toString());
    }
  }

  static (String, String) _resolveImageFormat(String path, String? declaredMime) {
    final normalizedMime = declaredMime?.trim().toLowerCase();
    if (normalizedMime == 'image/png') {
      return ('image/png', 'png');
    }
    if (normalizedMime == 'image/webp') {
      return ('image/webp', 'webp');
    }
    if (normalizedMime == 'image/jpeg' || normalizedMime == 'image/jpg') {
      return ('image/jpeg', 'jpg');
    }
    final lowerPath = path.toLowerCase();
    if (lowerPath.endsWith('.png')) return ('image/png', 'png');
    if (lowerPath.endsWith('.webp')) return ('image/webp', 'webp');
    return ('image/jpeg', 'jpg');
  }
}
