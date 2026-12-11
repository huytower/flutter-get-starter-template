import 'receipt_image.dart';

/// Outcome of `ReceiptImagePickerHelper.pickReceiptImages`.
class ReceiptImageBatchPickResult {
  const ReceiptImageBatchPickResult({
    this.images = const [],
    this.permissionDenied = false,
    this.failed = false,
    this.unreadableCount = 0,
    this.droppedCount = 0,
  });

  /// The readable photos, at most the requested limit.
  final List<ReceiptImage> images;
  final bool permissionDenied;

  /// The picker itself failed; nothing was read.
  final bool failed;

  /// Picked photos skipped because they could not be read.
  final int unreadableCount;

  /// Picked photos over the limit, left out (pickers without a limit, such
  /// as Android before the system photo picker).
  final int droppedCount;
}
