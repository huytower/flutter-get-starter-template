import 'dart:async';

import 'package:cc_sdk/export_cc_sdk.dart';
import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:domain_features/core/ai/ai_fallback_preference_datasource.dart';
import 'package:domain_features/core/contracts/guideline_provider.dart';
import 'package:domain_features/core/contracts/navigation_bar_visibility_provider.dart';
import 'package:domain_features/core/domain/entities/category_entity.dart';
import 'package:domain_features/core/domain/entities/wallet_entity.dart';
import 'package:domain_features/core/location/online_location_access.dart';
import 'package:domain_features/core/quick_entry/quick_entry_intent.dart';
import 'package:domain_features/features/category/domain/usecases/get_categories_usecase.dart';
import 'package:domain_features/features/liability/presentation/get_x/borrow_form_controller.dart';
import 'package:domain_features/features/liability/presentation/get_x/lend_form_controller.dart';
import 'package:domain_features/features/profile/domain/usecases/get_profile_settings_usecase.dart';
import 'package:domain_features/features/transaction/domain/entities/parsed_transaction_entity.dart';
import 'package:domain_features/features/transaction/domain/entities/smart_entry_input.dart';
import 'package:domain_features/features/transaction/domain/repositories/transaction_repository.dart';
import 'package:domain_features/features/transaction/domain/usecases/create_investment_transaction_usecase.dart';
import 'package:domain_features/features/transaction/presentation/get_x/expense_form_controller.dart';
import 'package:domain_features/features/transaction/presentation/get_x/income_form_controller.dart';
import 'package:domain_features/features/transaction/presentation/get_x/investment_form_controller.dart';
import 'package:domain_features/features/transaction/presentation/get_x/quick_entry_analytics.dart';
import 'package:domain_features/features/transaction/presentation/get_x/quick_entry_batch_committer.dart';
import 'package:domain_features/features/transaction/presentation/get_x/quick_entry_handler.dart';
import 'package:domain_features/features/transaction/presentation/get_x/quick_entry_parser.dart';
import 'package:domain_features/features/transaction/presentation/get_x/transaction_form_controller.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:multiple_result/multiple_result.dart';

/// Fakes for simulating voice quick entry on a real [ExpenseFormController]:
/// a recognizer the test makes "hear" words, and an AI that answers fixed
/// rows. The user keeps [voiceCoffee] and turned [voiceGym] off.

const voiceCoffee = CategoryEntity(
  id: 'coffee',
  nameKey: 'category.coffee',
  iconCode: 0xe541,
  groupId: 'g',
);

/// Turned off in category settings: the user does not keep it.
const voiceGym = CategoryEntity(
  id: 'gym',
  nameKey: 'category.gym',
  iconCode: 0xe28d,
  groupId: 'g',
  hasEnabled: false,
);

final voiceCash = WalletEntity(
  id: 'w1',
  name: 'Cash',
  balance: 0,
  iconCode: 0xe041,
  type: WalletType.cash,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

const voiceSpoken = 'One coffee, one dollar';

/// What the AI reads from [voiceSpoken].
const voiceOneCoffee = ParsedTransactionEntity(
  type: CategoryType.expense,
  amount: 1,
  categoryId: 'coffee',
  walletId: 'w1',
  note: 'Coffee',
);

/// The platform recognizer: [hear] delivers words, [pauseEnds] is its
/// silence timeout firing (the final result may still follow).
class FakeSpeechRecognizer implements CcSpeechRecognizer {
  void Function(String recognizedWords, bool hasFinal)? _onResult;
  void Function()? _onStopped;
  Duration? listenFor;
  Duration? pauseFor;
  int stopCalls = 0;

  @override
  bool get hasListening => _onStopped != null;

  @override
  Future<bool> startListening({
    required void Function(String recognizedWords, bool hasFinal) onResult,
    void Function()? onListeningStopped,
    String? localeId,
    Duration? listenFor,
    Duration? pauseFor,
  }) async {
    _onResult = onResult;
    _onStopped = onListeningStopped;
    this.listenFor = listenFor;
    this.pauseFor = pauseFor;
    return true;
  }

  void hear(String words, {bool isFinal = false}) =>
      _onResult?.call(words, isFinal);

  void pauseEnds() {
    final stopped = _onStopped;
    _onStopped = null;
    stopped?.call();
  }

  @override
  Future<void> stopListening() async {
    stopCalls++;
    _onResult = null;
    pauseEnds();
  }

  @override
  Future<List<String>> localeIds() async => const ['en_US', 'vi_VN'];
}

class _AgreedAiPreferences implements AiFallbackPreferenceDataSource {
  @override
  Future<bool> hasGeminiEnabled() async => true;

  @override
  Future<bool> hasCloudEnabled() async => true;

  @override
  Future<bool> hasUnderDailyLimit() async => true;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// The cloud AI answers [cloudRows]; while [gate] is set, it answers only
/// once the gate completes (to see the form while it reads).
class FakeQuickEntryParser implements QuickEntryParser {
  FakeQuickEntryParser(this.cloudRows);

  final List<ParsedTransactionEntity> cloudRows;
  final List<String> sentTexts = [];
  int sentImages = 0;
  Completer<void>? gate;

  @override
  final AiFallbackPreferenceDataSource aiPreferences = _AgreedAiPreferences();

  @override
  bool get canUseAiSmartEntry => true;

  @override
  bool get hasLocalParsing => false;

  @override
  Future<Result<List<CategoryEntity>, CcFailure>> loadCategories() async =>
      const Success([voiceCoffee, voiceGym]);

  @override
  Future<ParsedTransactionEntity> parseLocally(
    String text, {
    required String categoryType,
    List<String>? groupIds,
  }) async => const ParsedTransactionEntity();

  @override
  QuickEntryIntent? detectIntent(String text) => null;

  @override
  Future<Result<List<ParsedTransactionEntity>, CcFailure>> parseSmart({
    required SmartEntryInput input,
    required List<String> categoryTypes,
    List<String>? groupIds,
    String? languageCode,
    required int maxTransactions,
    ParsedTransactionEntity? localResult,
  }) async {
    if (input is SmartEntryTextInput) {
      sentTexts.add(input.text);
    } else {
      sentImages++;
    }
    await gate?.future;
    return Success(cloudRows);
  }
}

/// Records who holds the navigation bar hidden.
class FakeNavigationBar implements NavigationBarVisibilityProvider {
  final Set<Object> holders = {};
  final ValueNotifier<bool> _hidden = ValueNotifier(false);

  @override
  ValueListenable<bool> get hasHeldHidden => _hidden;

  @override
  void holdHidden(Object holder) {
    holders.add(holder);
    _hidden.value = true;
  }

  @override
  void release(Object holder) {
    holders.remove(holder);
    _hidden.value = holders.isNotEmpty;
  }
}

class _Categories implements GetCategoriesUseCase {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Settings implements GetProfileSettingsUseCase {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Create implements CreateInvestmentTransactionUseCase {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Unused
    implements
        TransactionRepository,
        GuidelineProvider,
        QuickEntryBatchCommitter {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// The tabs of the transaction page, each with its own quick entry.
enum VoiceForm { expense, income, investment, borrow, lend }

/// A real form of [kind], its quick entry wired to [speech] and [parser].
TransactionFormController voiceForm(
  VoiceForm kind,
  FakeSpeechRecognizer speech,
  FakeQuickEntryParser parser,
  NavigationBarVisibilityProvider navigationBar,
) {
  final handler = QuickEntryHandler(
    parser,
    speech,
    _Unused(),
    QuickEntryAnalytics(const CcNoopAnalytics()),
    navigationBar,
  );
  return switch (kind) {
    VoiceForm.expense => voiceExpenseForm(speech, parser, navigationBar),
    VoiceForm.income => IncomeFormController(_Unused(), _Categories(), handler),
    VoiceForm.investment => InvestmentFormController(
      _Categories(),
      _Settings(),
      _Create(),
      _Unused(),
      handler,
    ),
    VoiceForm.borrow => BorrowFormController(handler),
    VoiceForm.lend => LendFormController(handler),
  };
}

/// A real expense form with [voiceCash] selected, its quick entry wired to
/// [speech] and [parser].
ExpenseFormController voiceExpenseForm(
  FakeSpeechRecognizer speech,
  FakeQuickEntryParser parser, [
  NavigationBarVisibilityProvider? navigationBar,
]) {
  final form = ExpenseFormController(
    _Unused(),
    _Categories(),
    _Unused(),
    QuickEntryHandler(
      parser,
      speech,
      _Unused(),
      QuickEntryAnalytics(const CcNoopAnalytics()),
      navigationBar ?? FakeNavigationBar(),
    ),
    OnlineLocationAccess.offline(),
  );
  form.wallets.add(voiceCash);
  form.selectedWalletId.value = voiceCash.id;
  return form;
}

/// Answers the permission plugin as if the microphone were allowed.
void grantMicrophone() {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('flutter.baseflow.com/permissions/methods'),
        (call) async => switch (call.method) {
          'checkPermissionStatus' => 1,
          'requestPermissions' => {
            for (final permission in call.arguments as List) permission: 1,
          },
          _ => null,
        },
      );
}
