import 'receipt_image.dart';

/// Outcome of `ReceiptImagePickerHelper.pickReceiptImage` — distinguishes *why*
/// [image] is null so callers can show "permission denied" or "unreadable
/// image" vs. silently no-op on a plain cancel.
class ReceiptImagePickResult {
  const ReceiptImagePickResult({
    this.image,
    this.permissionDenied = false,
    this.failed = false,
  });

  final ReceiptImage? image;
  final bool permissionDenied;

  /// A photo was picked but could not be read (unsupported format, I/O error).
  final bool failed;
}
