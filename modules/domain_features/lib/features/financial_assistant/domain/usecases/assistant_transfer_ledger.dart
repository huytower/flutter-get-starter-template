import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:injectable/injectable.dart';
import 'package:message/export_message.dart';
import 'package:multiple_result/multiple_result.dart';

import '../../../../core/constant/currency_constants.dart';
import '../../../../core/domain/entities/category_entity.dart';
import '../../../../core/domain/entities/transaction_entity.dart';
import '../../../../core/domain/entities/wallet_entity.dart';
import '../../../../core/exchange_rates/currency_conversion_service.dart';
import '../../../transaction/domain/repositories/transaction_repository.dart';
import '../../../transaction/domain/usecases/create_wallet_transfer_usecase.dart';
import '../entities/assistant_catalog.dart';
import '../entities/assistant_entry.dart';
import '../entities/assistant_request.dart';

@injectable
class AssistantTransferLedger {
  const AssistantTransferLedger(
    this._transfer,
    this._transactions,
    this._conversion,
  );
  final CreateWalletTransferUseCase _transfer;
  final TransactionRepository _transactions;
  final CurrencyConversionService _conversion;

  Future<Result<AssistantEntry, CcFailure>> resolve(
    AssistantRequest request,
    AssistantCatalog catalog,
  ) async {
    final source = catalog.wallet(request.walletId);
    final destination = catalog.wallet(request.destinationWalletId);
    final amount = request.amount;
    if (source == null ||
        destination == null ||
        amount == null ||
        amount <= 0 ||
        amount > 1000000000000 ||
        source.type == WalletType.investment ||
        destination.type == WalletType.investment) {
      return const Error(CcValidationFailure(PrjLocaleKeys.assistant_missing));
    }
    if (source.id == destination.id) {
      return const Error(
        CcValidationFailure(
          PrjLocaleKeys.transaction_validation_transfer_wallets_different,
        ),
      );
    }
    final currency = CurrencyConstants.currentPrimaryCurrency;
    final book = await _convert(amount, request.currency ?? currency, currency);
    if (book.isError()) return Error(book.tryGetError()!);
    final sourceAmount = await _convert(
      book.tryGetSuccess()!,
      currency,
      source.currencyCode,
    );
    if (sourceAmount.isError()) return Error(sourceAmount.tryGetError()!);
    final destinationAmount = await _convert(
      book.tryGetSuccess()!,
      currency,
      destination.currencyCode,
    );
    if (destinationAmount.isError())
      return Error(destinationAmount.tryGetError()!);
    return Success(
      AssistantEntry(
        type: TransactionType.transferOut,
        wallet: source,
        destination: destination,
        destinationAmount: destinationAmount.tryGetSuccess()!,
        category: const CategoryEntity(
          id: '',
          nameKey: PrjLocaleKeys.transaction_transfer_money,
          iconCode: 0,
          groupId: '',
          type: TransactionType.transferOut,
        ),
        date: request.date ?? DateTime.now(),
        bookAmount: book.tryGetSuccess()!,
        walletAmount: sourceAmount.tryGetSuccess()!,
        hasTime: request.hasTime,
        note: request.note ?? '',
      ),
    );
  }

  Future<Result<TransactionEntity, CcFailure>> record(
    AssistantEntry entry, {
    required String id,
    required bool Function() canWrite,
  }) async {
    if (!canWrite())
      return const Error(
        CcValidationFailure(PrjLocaleKeys.assistant_cancelled),
      );
    final existing = await _transactions.getTransactionById(id);
    if (existing.isError()) return Error(existing.tryGetError()!);
    if (existing.tryGetSuccess() case final record?) {
      return await verify(entry, record)
          ? Success(record)
          : const Error(
              CcValidationFailure(PrjLocaleKeys.assistant_verify_pending),
            );
    }
    // An incomplete pair must be investigated, never replaced by a retry.
    final mirror = await _transactions.getTransactionById('${id}_in');
    if (mirror.isError()) return Error(mirror.tryGetError()!);
    if (mirror.tryGetSuccess() != null) {
      return const Error(
        CcValidationFailure(PrjLocaleKeys.assistant_verify_pending),
      );
    }
    final saved = await _transfer(
      CreateWalletTransferParams(
        sourceWalletId: entry.wallet.id,
        destinationWalletId: entry.destination!.id,
        amount: entry.bookAmount,
        categoryLabel: el.tr(PrjLocaleKeys.transaction_transfer_money),
        date: entry.date,
        note: entry.note,
        transactionId: id,
        canWrite: canWrite,
        expectedSourceAmount: entry.walletAmount,
        expectedDestinationAmount: entry.destinationAmount,
      ),
    );
    if (saved.isError()) return Error(saved.tryGetError()!);
    final found = await _transactions.getTransactionById(id);
    if (found.isError()) return Error(found.tryGetError()!);
    final record = found.tryGetSuccess();
    return record != null && await verify(entry, record)
        ? Success(record)
        : const Error(
            CcValidationFailure(PrjLocaleKeys.assistant_verify_pending),
          );
  }

  Future<Result<List<TransactionEntity>, CcFailure>> duplicates(
    AssistantEntry entry,
    List<TransactionEntity> records,
  ) async {
    String normalize(String? value) => (value ?? '').toLowerCase().replaceAll(
      RegExp(r'[^\p{L}\p{N}]', unicode: true),
      '',
    );
    final matches = <TransactionEntity>[];
    for (final record in records) {
      if (record.hasDeleted ||
          record.type != TransactionType.transferOut ||
          record.walletId != entry.wallet.id ||
          record.amount != entry.walletAmount ||
          record.currencyCode != entry.wallet.currencyCode ||
          normalize(record.note) != normalize(entry.note))
        continue;
      if (entry.hasTime &&
          (record.date.hour != entry.date.hour ||
              record.date.minute != entry.date.minute))
        continue;
      final linked = await _transactions.getTransactionById(
        '${record.transferId}_in',
      );
      if (linked.isError()) return Error(linked.tryGetError()!);
      final mirror = linked.tryGetSuccess();
      if (mirror == null || mirror.hasDeleted) {
        return const Error(
          CcValidationFailure(PrjLocaleKeys.assistant_verify_pending),
        );
      }
      if (mirror.type == TransactionType.transferIn &&
          mirror.transferId == record.transferId &&
          mirror.walletId == entry.destination?.id &&
          mirror.amount == entry.destinationAmount &&
          mirror.currencyCode == entry.destination?.currencyCode &&
          normalize(mirror.note) == normalize(entry.note) &&
          mirror.date.isAtSameMomentAs(record.date))
        matches.add(record);
    }
    return Success(matches);
  }

  Future<bool> verify(AssistantEntry entry, TransactionEntity record) async {
    bool sameDay(DateTime first, DateTime second) =>
        first.year == second.year &&
        first.month == second.month &&
        first.day == second.day;
    final dateMatches = sameDay(entry.date, DateTime.now())
        ? sameDay(entry.date, record.date)
        : entry.date.isAtSameMomentAs(record.date);
    if (record.hasDeleted ||
        !dateMatches ||
        record.type != TransactionType.transferOut ||
        record.transferId == null ||
        record.walletId != entry.wallet.id ||
        record.currencyCode != entry.wallet.currencyCode ||
        record.amount != entry.walletAmount ||
        record.note != entry.note)
      return false;
    final mirror = (await _transactions.getTransactionById(
      '${record.transferId}_in',
    )).tryGetSuccess();
    return mirror != null &&
        !mirror.hasDeleted &&
        mirror.type == TransactionType.transferIn &&
        mirror.transferId == record.transferId &&
        mirror.walletId == entry.destination?.id &&
        mirror.currencyCode == entry.destination?.currencyCode &&
        mirror.amount == entry.destinationAmount &&
        mirror.note == entry.note &&
        mirror.date.isAtSameMomentAs(record.date);
  }

  Future<Result<int, CcFailure>> _convert(int amount, String from, String to) =>
      from.toUpperCase() == to.toUpperCase()
      ? Future.value(Success(amount))
      : _conversion.convertAmount(
          amount: amount,
          fromCurrency: from,
          toCurrency: to,
        );
}
