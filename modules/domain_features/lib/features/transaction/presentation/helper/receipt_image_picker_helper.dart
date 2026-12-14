import 'package:cc_micro_features/export_micro_features.dart'
    show CcAssistantImagePicker;
import 'package:flutter/services.dart' show PlatformException;
import 'package:image_picker/image_picker.dart';

import 'receipt_image.dart';
import 'receipt_image_batch_pick_result.dart';
import 'receipt_image_pick_result.dart';

export 'receipt_image.dart';
export 'receipt_image_batch_pick_result.dart';
export 'receipt_image_pick_result.dart';

/// Picks receipt images (camera or gallery) as [ReceiptImage]s.
/// Never throws — backs a best-effort entry that must degrade gracefully
/// rather than crash; failures come back as flags on the result.
abstract final class ReceiptImagePickerHelper {
  static final ImagePicker _picker = ImagePicker();
  static const double _maxImageDimension = 2048;

  static Future<ReceiptImagePickResult> pickReceiptImage({
    required bool fromCamera,
  }) async {
    try {
      // imageQuality isn't a reliable JPEG guarantee — both platforms skip
      // re-encoding for images with an alpha channel (most PNG screenshots).
      // Sniff the real format from the bytes instead.
      final file = await _picker.pickImage(
        source: fromCamera ? ImageSource.camera : ImageSource.gallery,
        maxWidth: _maxImageDimension,
        maxHeight: _maxImageDimension,
        imageQuality: 85,
      );
      if (file == null) return const ReceiptImagePickResult();
      final image = await _toPickedImage(file);
      if (image == null) return const ReceiptImagePickResult(failed: true);
      return ReceiptImagePickResult(image: image);
    } on PlatformException catch (e) {
      final hasPermissionDenied = _hasPermissionDenied(e);
      return ReceiptImagePickResult(
        permissionDenied: hasPermissionDenied,
        failed: !hasPermissionDenied,
      );
    } catch (_) {
      return const ReceiptImagePickResult(failed: true);
    }
  }

  static Future<ReceiptImageBatchPickResult> pickReceiptImages({
    required int limit,
  }) async {
    try {
      final files = await _picker.pickMultiImage(
        maxWidth: _maxImageDimension,
        maxHeight: _maxImageDimension,
        imageQuality: 85,
        limit: limit,
      );
      final images = <ReceiptImage>[];
      var unreadableCount = 0;
      for (final file in files.take(limit)) {
        final image = await _toPickedImage(file);
        if (image == null) {
          unreadableCount++;
        } else {
          images.add(image);
        }
      }
      return ReceiptImageBatchPickResult(
        images: images,
        unreadableCount: unreadableCount,
        droppedCount: files.length > limit ? files.length - limit : 0,
      );
    } on PlatformException catch (e) {
      final hasPermissionDenied = _hasPermissionDenied(e);
      return ReceiptImageBatchPickResult(
        permissionDenied: hasPermissionDenied,
        failed: !hasPermissionDenied,
      );
    } catch (_) {
      return const ReceiptImageBatchPickResult(failed: true);
    }
  }

  /// Photos of a pick whose result outlived the app process: Android may
  /// close the app while the camera or photo picker is open (low memory),
  /// and keeps the result for the next start. Empty when there is none,
  /// and on platforms without this (iOS).
  static Future<List<ReceiptImage>> retrieveLostReceipts() async {
    try {
      final response = await _picker.retrieveLostData();
      if (response.isEmpty) return const [];
      final files = response.files ?? [?response.file];
      final images = <ReceiptImage>[];
      for (final file in files) {
        final image = await _toPickedImage(file);
        if (image != null) images.add(image);
      }
      return images;
    } catch (_) {
      return const [];
    }
  }

  static Future<ReceiptImage?> _toPickedImage(XFile file) async {
    try {
      final bytes = await file.readAsBytes();
      final mimeType = CcAssistantImagePicker.detectMimeType(bytes);
      if (mimeType == null) return null;
      return ReceiptImage(path: file.path, bytes: bytes, mimeType: mimeType);
    } catch (_) {
      return null;
    }
  }

  // image_picker_android/image_picker_ios both use these exact codes
  // for a denied camera or photo-library permission.
  static bool _hasPermissionDenied(PlatformException e) =>
      e.code == 'camera_access_denied' || e.code == 'photo_access_denied';
}
