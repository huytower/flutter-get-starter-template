import 'dart:convert';
import 'dart:typed_data';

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
      final mimeType = _detectImageMimeType(bytes);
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

  /// HEIF brands of the ISO-BMFF `ftyp` box, by the MIME type the cloud
  /// vision model accepts for them (AVIF shares the box but is not accepted).
  static const Map<String, String> _heifBrands = {
    'heic': 'image/heic',
    'heix': 'image/heic',
    'hevc': 'image/heic',
    'hevx': 'image/heic',
    'heim': 'image/heic',
    'heis': 'image/heic',
    'mif1': 'image/heif',
    'msf1': 'image/heif',
    'heif': 'image/heif',
  };

  /// Sniffs the format from the magic-number header; null (not a guessed
  /// JPEG) on an unrecognized signature, so a corrupt file fails the pick
  /// rather than reaching the cloud fallback under a wrong MIME type.
  static String? _detectImageMimeType(Uint8List bytes) {
    if (bytes.length >= 4 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return 'image/png';
    }
    if (bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF) {
      return 'image/jpeg';
    }
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return 'image/webp';
    }
    // iPhone photos (HEIC) when the picker passes them through unconverted.
    if (bytes.length >= 12 && _asciiAt(bytes, 4) == 'ftyp') {
      return _heifBrands[_asciiAt(bytes, 8)];
    }
    return null;
  }

  /// The four bytes at [offset] as text (a box type or brand).
  static String _asciiAt(Uint8List bytes, int offset) =>
      ascii.decode(bytes.sublist(offset, offset + 4), allowInvalid: true);
}
