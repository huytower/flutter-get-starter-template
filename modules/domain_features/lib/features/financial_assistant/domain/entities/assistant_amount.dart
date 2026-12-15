/// Whole currency amounts, including the abbreviated labels offered in chat.
abstract final class AssistantAmount {
  static final _prefix = RegExp(
    r'^\s*(?:(?:VND|USD|EUR|JPY|KRW|CNY|[$€¥₩])\s*)?'
    r'([1-9]\d{0,2}(?:[.,]\d{3})+|[1-9]\d*(?:[.,]\d{1,2})?)'
    r'(tr|tỷ|[kmb])?(?=$|[\s,;đ₫$€¥₩])(?![.,]\d)',
    caseSensitive: false,
  );

  static int? parsePrefix(String text) {
    final match = _prefix.firstMatch(text);
    if (match == null) return null;
    final suffix = match.group(2)?.toLowerCase();
    final raw = match.group(1)!;
    final num? value;
    if (suffix == null) {
      if (!RegExp(r'^[1-9]\d*$|^[1-9]\d{0,2}(?:[.,]\d{3})+$').hasMatch(raw))
        return null;
      value = int.tryParse(raw.replaceAll(RegExp(r'[.,]'), ''));
    } else {
      value = double.tryParse(raw.replaceAll(',', '.'));
    }
    final multiplier = switch (suffix) {
      'k' => 1000,
      'm' || 'tr' => 1000000,
      'b' || 'tỷ' => 1000000000,
      _ => 1,
    };
    final amount = value == null ? null : value * multiplier;
    if (amount == null ||
        !amount.isFinite ||
        amount <= 0 ||
        amount > 1000000000000 ||
        amount != amount.round())
      return null;
    return amount.round();
  }
}
