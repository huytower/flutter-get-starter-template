import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:injectable/injectable.dart';
import 'package:message/export_message.dart';
import 'package:multiple_result/multiple_result.dart';

import '../../../../core/constant/currency_constants.dart';
import '../../../../core/domain/entities/transaction_entity.dart';
import '../../../../core/exchange_rates/currency_conversion_service.dart';
import '../../../transaction/domain/repositories/transaction_repository.dart';
import '../../../transaction/domain/usecases/create_transaction_usecase.dart';
import '../entities/assistant_catalog.dart';
import '../entities/assistant_entry.dart';
import '../entities/assistant_operation.dart';
import '../entities/assistant_request.dart';
import 'assistant_asset_ledger.dart';
import 'assistant_transfer_ledger.dart';

@injectable
class AssistantLedger {
  const AssistantLedger(
    this._repository,
    this._create,
    this._conversion,
    this._assets,
    this._transfers,
  );

  final AssistantAssetLedger _assets;
  final AssistantTransferLedger _transfers;
  final TransactionRepository _repository;
  final CreateTransactionUseCase _create;
  final CurrencyConversionService _conversion;

  Future<Result<AssistantEntry, CcFailure>> resolve(
    AssistantRequest request,
    AssistantCatalog catalog,
  ) async {
    if (request.type == TransactionType.transferOut) {
      return _transfers.resolve(request, catalog);
    }
    if (AssistantOperation.assets.contains(request.type))
      return _assets.resolve(request, catalog);
    final wallet = catalog.wallet(request.walletId);
    final category = catalog.category(request.categoryId, request.type);
    final date = request.date ?? DateTime.now();
    final amount = request.amount;
    final note = request.note ?? '';
    if (wallet == null ||
        category == null ||
        amount == null ||
        !const {
          TransactionType.expense,
          TransactionType.income,
        }.contains(request.type)) {
      return const Error(CcValidationFailure(PrjLocaleKeys.assistant_missing));
    }

    final currency = CurrencyConstants.currentPrimaryCurrency;
    final book = await _convert(amount, request.currency ?? currency, currency);
    final bookAmount = book.tryGetSuccess();
    if (bookAmount == null) return Error(book.tryGetError()!);
    final stored = await _convert(bookAmount, currency, wallet.currencyCode);
    final walletAmount = stored.tryGetSuccess();
    if (walletAmount == null) return Error(stored.tryGetError()!);

    return Success(
      AssistantEntry(
        wallet: wallet,
        category: category,
        date: date,
        bookAmount: bookAmount,
        walletAmount: walletAmount,
        hasTime: request.hasTime,
        note: note,
      ),
    );
  }

  Future<Result<List<TransactionEntity>, CcFailure>> duplicates(
    AssistantEntry entry,
  ) async {
    final result = await _day(entry.date);
    final records = result.tryGetSuccess();
    if (records == null) return Error(result.tryGetError()!);
    if (entry.transactionType == TransactionType.transferOut) {
      return _transfers.duplicates(entry, records);
    }
    return Success(
      records.where((record) {
        if (record.hasDeleted ||
            record.hasTransfer ||
            record.type != entry.transactionType ||
            record.walletId != entry.wallet.id ||
            record.currencyCode != entry.wallet.currencyCode ||
            record.amount != entry.walletAmount ||
            record.categoryId != entry.category.id)
          return false;
        if (entry.hasTime &&
            (record.date.toLocal().hour != entry.date.toLocal().hour ||
                record.date.toLocal().minute != entry.date.toLocal().minute))
          return false;
        if (entry.investment != null &&
            record.investmentWalletId != entry.investment!.id)
          return false;
        if (entry.liability != null) {
          final debt = entry.liability!.liability;
          if (record.liabilityId != null
              ? record.liabilityId != debt.id
              : _normalize(record.category) != _normalize(debt.categoryLabel))
            return false;
        }
        return _normalize(record.note) == _normalize(entry.note);
      }).toList(),
    );
  }

  Future<Result<List<TransactionEntity>, CcFailure>> lookup(
    AssistantRequest request,
    AssistantCatalog catalog,
  ) async {
    final date = request.date;
    final result = date == null
        ? await _repository.getListTransactions()
        : await _day(date);
    final records = result.tryGetSuccess();
    if (records == null) return Error(result.tryGetError()!);

    final wallet = catalog.wallet(request.walletId);
    final category = catalog.category(request.categoryId, request.type);
    final amount = request.amount;
    // Lookup uses date, transaction type and category. Amount and wallet remain
    // optional explicit filters supplied by the user's query.
    final liability = catalog
        .liability(request.liabilityId, request.type)
        ?.liability;
    final matches = <TransactionEntity>[];
    for (final record in records) {
      if (record.hasDeleted ||
          record.hasTransfer ||
          record.type == TransactionType.investmentIn)
        continue;
      if (request.investmentWalletId != null &&
              record.investmentWalletId != request.investmentWalletId ||
          request.liabilityId != null &&
              (liability == null ||
                  (record.liabilityId != null
                      ? record.liabilityId != liability.id
                      : _normalize(record.category) !=
                            _normalize(liability.categoryLabel))))
        continue;
      if (request.type != null && request.type != record.type ||
          wallet != null && wallet.id != record.walletId ||
          category != null && category.id != record.categoryId)
        continue;
      if (amount != null) {
        final expected = await _convert(
          amount,
          request.currency ?? CurrencyConstants.currentPrimaryCurrency,
          record.currencyCode,
        );
        final expectedAmount = expected.tryGetSuccess();
        if (expectedAmount == null) return Error(expected.tryGetError()!);
        if (record.amount != expectedAmount) continue;
      }
      matches.add(record);
      if (matches.length == 5) break;
    }
    return Success(matches);
  }

  Future<Result<TransactionEntity, CcFailure>> record(
    AssistantEntry entry, {
    required String id,
    required bool Function() canWrite,
  }) => entry.transactionType == TransactionType.transferOut
      ? _transfers.record(entry, id: id, canWrite: canWrite)
      : AssistantOperation.assets.contains(entry.transactionType)
      ? _assets.record(entry, id: id, canWrite: canWrite)
      : _create.create(
          CreateTransactionParams(
            type: entry.transactionType,
            amount: entry.bookAmount,
            categoryId: entry.category.id,
            categoryLabel: el.tr(entry.category.nameKey),
            categoryIconCode: entry.category.iconCode,
            categoryIconFamily: entry.category.iconFamily,
            walletId: entry.wallet.id,
            note: entry.note,
            date: entry.date,
          ),
          transactionId: id,
          expectedWalletAmount: entry.walletAmount,
          canWrite: canWrite,
        );

  Future<bool> verify(AssistantEntry entry, TransactionEntity record) =>
      entry.transactionType == TransactionType.transferOut
      ? _transfers.verify(entry, record)
      : AssistantOperation.assets.contains(entry.transactionType)
      ? _assets.verify(entry, record)
      : Future.value(true);

  Future<Result<TransactionEntity?, CcFailure>> find(String id) =>
      _repository.getTransactionById(id);

  Future<Result<List<TransactionEntity>, CcFailure>> _day(DateTime date) =>
      _repository.getTransactionsByPeriod(
        DateTime(date.year, date.month, date.day),
        DateTime(
          date.year,
          date.month,
          date.day + 1,
        ).subtract(const Duration(microseconds: 1)),
      );

  Future<Result<int, CcFailure>> _convert(
    int amount,
    String from,
    String to,
  ) async {
    if (from.toUpperCase() == to.toUpperCase()) return Success(amount);
    return _conversion.convertAmount(
      amount: amount,
      fromCurrency: from,
      toCurrency: to,
    );
  }

  static String _normalize(String? value) => (value ?? '')
      .toLowerCase()
      .replaceAll(RegExp(r'[^\p{L}\p{N}]', unicode: true), '');
}
