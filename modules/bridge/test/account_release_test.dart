import 'package:bridge/src/impl/financial_refresh_provider_impl.dart';
import 'package:domain_features/export_domain_features.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

class _AdviceCache extends Fake implements AiAdviceCacheDataSource {
  int clears = 0;
  @override
  Future<void> clearCache() async => clears++;
}

class _Expense extends GetxController implements ExpenseFormController {
  int clears = 0;
  @override
  void clearForAccount() => clears++;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => Get.reset());

  test('account release clears mounted drafts and the advice cache', () async {
    final expense = Get.put<ExpenseFormController>(_Expense());
    final cache = _AdviceCache();
    await FinancialRefreshProviderImpl(cache).releaseAllLoaded();
    expect((expense as _Expense).clears, 1);
    expect(cache.clears, 1);
  });
}
