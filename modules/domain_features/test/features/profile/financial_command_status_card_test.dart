import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/features/firestore/financial_command_entry.dart';
import 'package:domain_features/features/firestore/financial_data_sync_service.dart';
import 'package:domain_features/features/profile/presentation/widgets/financial_command_status_card.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/localization.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/translations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Translations;
import 'package:message/export_message.dart';
import 'package:theme/export_theme.dart';

import '../../adaptive/adaptive_test_devices.dart';

class _Sync extends Fake implements FinancialDataSyncService {
  @override
  final RxBool hasSyncing = false.obs;
  @override
  final List<FinancialCommandEntry> financialCommands = [
    const FinancialCommandEntry(
      id: 'pending',
      request: {
        'operation': {'kind': 'reconcile'},
      },
    ),
    const FinancialCommandEntry(
      id: 'rejected',
      request: {
        'operation': {
          'kind': 'saveTransactions',
          'records': [
            {
              'amount': 50000,
              'currencyCode': 'VND',
              'category': 'Coffee',
              'note': 'Retained note',
            },
          ],
        },
      },
      result: {'status': 'rejected', 'code': 'revision-conflict'},
    ),
  ];
  int dismissed = 0;
  @override
  Future<void> dismissFinancialProposal(String id) async => dismissed++;
}

void main() {
  setUp(() {
    Localization.load(
      const Locale('en'),
      translations: Translations(CodegenLoader.mapLocales['en']!),
    );
  });
  for (final style in AppStyle.values) {
    for (final window in CcReferenceWindows.all) {
      testWidgets('pending/rejected status fits ${style.name} ${window.name}', (
        tester,
      ) async {
        setTestDevice(tester, window);
        final sync = _Sync();
        await tester.pumpWidget(
          MaterialApp(
            theme: createLightTheme(style),
            home: Scaffold(
              body: CcSideSafeArea(
                padVertical: true,
                child: SingleChildScrollView(
                  child: CcMaxWidth.content(
                    child: FinancialCommandStatusCard(service: sync),
                  ),
                ),
              ),
            ),
          ),
        );
        expect(
          find.text(
            'Awaiting confirmation. These changes are still a proposal.',
          ),
          findsOneWidget,
        );
        expect(
          find.textContaining('Confirmed balances have been restored'),
          findsOneWidget,
        );
        expect(sync.dismissed, 0);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
