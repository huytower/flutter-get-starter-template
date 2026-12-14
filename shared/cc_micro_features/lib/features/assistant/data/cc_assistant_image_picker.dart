import 'dart:convert';
import 'dart:typed_data';

import 'package:cc_sdk/export_cc_sdk.dart';
import 'package:image_picker/image_picker.dart';

/// Picks an image for the composer. Cancellation returns null.
class CcAssistantImagePicker {
  CcAssistantImagePicker({ImagePicker? picker})
    : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;
  static const maxImageBytes = 8 * 1024 * 1024;

  Future<CcAiImage?> pick({required bool fromCamera}) async {
    final file = await _picker.pickImage(
      source: fromCamera ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 2048,
      maxHeight: 2048,
      imageQuality: 85,
    );
    if (file == null) return null;
    if (await file.length() > maxImageBytes) {
      throw const FormatException('Image exceeds the attachment size limit');
    }
    final bytes = await file.readAsBytes();
    final mimeType = detectMimeType(bytes);
    if (mimeType == null || bytes.lengthInBytes > maxImageBytes) {
      throw const FormatException('Unsupported image attachment');
    }
    return CcAiImage(bytes: bytes, mimeType: mimeType);
  }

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
  static String? detectMimeType(Uint8List bytes) {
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
