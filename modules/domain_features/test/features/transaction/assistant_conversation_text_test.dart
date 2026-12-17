import 'package:cc_bridge/export_cc_bridge.dart' show SessionContract;
import 'package:cc_sdk/export_cc_sdk.dart' show CcAiImage;
import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:domain_features/features/financial_assistant/domain/entities/assistant_catalog.dart';
import 'package:domain_features/features/financial_assistant/domain/entities/assistant_request.dart';
import 'package:domain_features/features/financial_assistant/domain/usecases/assistant_ledger.dart';
import 'package:domain_features/features/financial_assistant/domain/usecases/interpret_assistant_request_usecase.dart';
import 'package:domain_features/features/financial_assistant/domain/usecases/load_assistant_catalog_usecase.dart';
import 'package:domain_features/features/financial_assistant/presentation/state/assistant_conversation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:multiple_result/multiple_result.dart';

void main() {
  test(
    'the bubble keeps the submitted prose while interpretation trims input',
    () async {
      final interpret = _Interpret();
      final chat = AssistantConversation(
        interpret,
        _Catalog(),
        _Ledger(),
        _Session(),
      );
      addTearDown(chat.dispose);
      const original = '  Nhận 200K tiền trợ cấp vào ví Ngân hàng.  ';
      await chat.send(original, 'vi');
      expect(chat.messages.first.text, original);
      expect(chat.messages.first.hasUser, isTrue);
      expect(interpret.received, original.trim());
      expect(chat.messages.last.text, 'OK');
    },
  );
}

class _Session extends Fake implements SessionContract {
  @override
  CcUserEntity? get currentUser => null;
  @override
  Stream<CcUserEntity?> get userStream => const Stream.empty();
}

class _Catalog extends Fake implements LoadAssistantCatalogUseCase {
  @override
  Future<Result<AssistantCatalog, CcFailure>> call() async =>
      const Success(AssistantCatalog([], []));
}

class _Ledger extends Fake implements AssistantLedger {}

class _Interpret extends Fake implements InterpretAssistantRequestUseCase {
  String? received;
  @override
  Future<Result<AssistantRequest, CcFailure>> call({
    required String text,
    required List<String> conversation,
    required AssistantCatalog catalog,
    required String language,
    required bool Function() isCurrent,
    AssistantRequest? previous,
    CcAiImage? image,
  }) async {
    received = text;
    return const Success(AssistantRequest(action: 'chat', reply: 'OK'));
  }
}
