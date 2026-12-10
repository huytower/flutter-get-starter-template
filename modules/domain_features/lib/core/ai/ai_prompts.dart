import 'package:domain_features/core/constant/currency_catalog.dart';
import 'package:domain_features/core/domain/entities/category_entity.dart';

import 'smart_entry_context.dart';

abstract final class AiPrompts {
  static String smartEntryText({
    required String text,
    required SmartEntryContext context,
    required int maxTransactions,
  }) =>
      'You extract ${_kind(context)} transactions from a short free-text or '
      'dictated quick-entry string in any language (Vietnamese is the most '
      'common). '
      'Text: "$text". '
      'For each transaction extract the amount, a category id, a wallet id, '
      'the transaction date and a short note (merchant/item). '
      'Usually the text describes exactly one transaction. Never split one '
      'purchase into several transactions because of quantities or item '
      'lists (e.g. "2 ly cafe 50k" is one transaction). Return several '
      'transactions only when the text clearly describes separate payments '
      '(e.g. "an pho 50k, cafe 30k"). Return an empty array when no '
      'transaction is described. '
      '${_limitSentence(maxTransactions)} '
      '${_typeSentence(context)}'
      '${currencySentence(context.currency)} '
      '${noteLanguageSentence(context.language)} '
      '${todaySentence(context.today)} '
      'IMPORTANT: If the text contains relative dates like "hôm qua" (yesterday), '
      '"hôm kia" (the day before yesterday), or specific dates, resolve them '
      "relative to the provided today's date. "
      '${categoryOptions(context)} '
      '${walletOptions(context.wallets)}';

  static String smartEntryImages({
    required int imageCount,
    required SmartEntryContext context,
    required int maxTransactions,
  }) =>
      'You are given $imageCount ${imageCount == 1 ? 'image' : 'images'} '
      'related to ${_kind(context)} transactions. '
      'First set "documentKind". '
      '"single_receipt": one receipt, invoice, bill, payment confirmation or '
      'bank transfer screenshot. It is exactly ONE transaction at the final '
      'amount paid (after tax and discount), however many line items it '
      'lists. '
      '"transaction_list": a bank or e-wallet transaction history, a '
      'statement, an expense ledger or notebook page, or several separate '
      'receipts shown together. Every transaction row or receipt is its own '
      'transaction. '
      '"not_financial": anything else, in which case "transactions" is an '
      'empty array. '
      'For a single_receipt the note is the merchant name; when line items '
      'are shown, list them concisely like "Item1, Item2...". '
      "For a transaction_list use each row's own description as its note, "
      'skip balance and total lines, headers, promotions and rows that are '
      'pending, failed or cancelled, and resolve date headers such as '
      '"Hôm nay" or "Hôm qua" relative to today. If the same transaction '
      'appears in more than one image (overlapping screenshots), return it '
      'only once. '
      'For each transaction extract the amount, a category id, a wallet id, '
      'the transaction date if one is shown, and a short note. '
      '${_limitSentence(maxTransactions)} '
      '${_typeSentence(context)}'
      '${currencySentence(context.currency)} '
      '${noteLanguageSentence(context.language)} '
      '${todaySentence(context.today)} '
      '${categoryOptions(context)} '
      '${walletOptions(context.wallets)}';

  static String currencySentence(CurrencyDefinition currency) =>
      "The user's primary currency is ${currency.code} (${currency.symbol}). "
      'Return "amount" as the number exactly as written, in whole units of '
      'the currency it is written in, keeping any decimals (e.g. 12.5 for 12 '
      'and a half) and never converting it to another currency or to cents. '
      'Amounts with no currency written or shown are in ${currency.code}. '
      'Return "currencyCode" as the ISO 4217 code of '
      'any currency that is written or shown, by symbol, code or name '
      '(\$ is USD, € is EUR, ₩ is KRW, đ is VND, 円 is JPY, 元 is CNY, and ¥ '
      'is ${currency.code} when that is JPY or CNY, otherwise JPY), even if '
      'it is not a currency this app supports. Expand shorthand such as 50k, '
      '50 nghìn, 1,5 triệu / 1.5tr (1,500,000), 千 / 천 (1,000), 万 / 만 '
      '(10,000), 億 / 亿 / 억 (100,000,000). A "." or "," followed by exactly '
      'three digits is a thousands separator, otherwise it is a decimal '
      'separator.';

  static String noteLanguageSentence(String language) =>
      'Write "note" in $language, whatever language the input is in, but '
      'keep merchant, brand and product names as written.';

  static String todaySentence(DateTime today) {
    final iso =
        '${today.year.toString().padLeft(4, '0')}-'
        '${today.month.toString().padLeft(2, '0')}-'
        '${today.day.toString().padLeft(2, '0')}';
    return "Today's date is $iso.";
  }

  static String categoryOptions(SmartEntryContext context) {
    if (!context.hasMixed) {
      return 'Available categories (id: label): '
          '${_options(context.categories)}.';
    }
    return [
      for (final type in context.types)
        '${_typeTitle(type)} categories (id: label): ${_options(context.categories.where((c) => c.type == type))}.',
    ].join(' ');
  }

  static String walletOptions(List<AiPromptWallet> wallets) {
    if (wallets.isEmpty) return '';
    final options = wallets.map((w) => '${w.id}: ${w.name}').join(', ');
    return 'Available wallets (id: name): $options.';
  }

  static String fieldTransactions(int maxTransactions) => maxTransactions == 1
      ? 'The single most prominent transaction, or an empty array if there '
            'is none.'
      : 'Every separate transaction found, at most $maxTransactions, or an '
            'empty array if there is none.';

  static const String fieldDocumentKind =
      'What the image(s) show: one receipt/invoice/payment confirmation '
      '(single_receipt), a list of several transactions such as a bank or '
      'wallet history (transaction_list), or something unrelated '
      '(not_financial).';

  static const String fieldType =
      '"expense" for money spent, "income" for money received.';

  static String fieldAmount(CurrencyDefinition currency) =>
      'Total transaction amount in whole units of the currency it is '
      'written in (${currency.code} when none is stated), decimals '
      'allowed, never converted, or null if not determinable.';

  static const String fieldCurrencyCode =
      'ISO 4217 code of any currency written or shown in the input '
      '(even an unsupported one), or null if none is stated.';

  static const String fieldCategoryId =
      'Best-matching category id from the offered list, '
      'or null if none fits.';

  static const String fieldWalletId =
      'Best-matching wallet id from the offered list, '
      'or null if none fits.';

  static const String fieldDate =
      'Transaction date as YYYY-MM-DD, or null if not '
      'stated/shown.';

  static String fieldNote(String language) =>
      'Short note describing the purchase (merchant or '
      'item), in $language, or null.';

  static String _options(Iterable<AiPromptCategory> categories) =>
      categories.map((c) => '${c.id}: ${c.label}').join(', ');

  static String _typeTitle(String type) => switch (type) {
    CategoryType.expense => 'Expense',
    CategoryType.income => 'Income',
    CategoryType.investment => 'Investment',
    CategoryType.liability => 'Loan/debt',
    _ => type,
  };

  static String _kind(SmartEntryContext context) => context.hasMixed
      ? 'personal expense or income'
      : _amountKind(context.defaultType);

  static String _limitSentence(int maxTransactions) => maxTransactions == 1
      ? 'Return only the single most prominent transaction.'
      : 'Return at most $maxTransactions transactions, in the order they '
            'appear.';

  static String _typeSentence(SmartEntryContext context) => context.hasMixed
      ? 'Set "type" to "expense" for money spent or paid out (a minus sign, '
            'an outgoing transfer) and "income" for money received (a plus '
            'sign, salary, refunds, an incoming transfer), and pick '
            '"categoryId" only from the categories of that same type. '
      : '';

  static String _amountKind(String categoryType) => switch (categoryType) {
    CategoryType.income => 'personal income',
    CategoryType.investment => 'investment contribution or return',
    CategoryType.liability => 'loan/debt',
    _ => 'personal expense',
  };
}
