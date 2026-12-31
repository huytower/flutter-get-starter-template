// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:async' as _i687;

import 'package:cc_bridge/export_cc_bridge.dart' as _i727;
import 'package:cc_micro_features/features/auth/domain/repositories/auth_repository.dart'
    as _i846;
import 'package:cc_micro_features/features/auth/domain/usecases/delete_account_usecase.dart'
    as _i308;
import 'package:cc_sdk/export_cc_sdk.dart' as _i54;
import 'package:cloud_functions/cloud_functions.dart' as _i809;
import 'package:dio/dio.dart' as _i361;
import 'package:domain_features/core/ai/ai_advice_cache_datasource.dart'
    as _i866;
import 'package:domain_features/core/ai/ai_fallback_preference_datasource.dart'
    as _i306;
import 'package:domain_features/core/ai/ai_quick_entry_config_repository.dart'
    as _i563;
import 'package:domain_features/core/contracts/category_change_provider.dart'
    as _i423;
import 'package:domain_features/core/contracts/financial_refresh_provider.dart'
    as _i953;
import 'package:domain_features/core/contracts/guideline_provider.dart'
    as _i373;
import 'package:domain_features/core/contracts/navigation_bar_visibility_provider.dart'
    as _i789;
import 'package:domain_features/core/contracts/user_level_provider.dart'
    as _i136;
import 'package:domain_features/core/currency/book_currency_aligner.dart'
    as _i62;
import 'package:domain_features/core/currency/record_currency_rebaser.dart'
    as _i676;
import 'package:domain_features/core/data/sync/account_cleanup_diagnostics.dart'
    as _i688;
import 'package:domain_features/core/data/sync/financial_account_deletion.dart'
    as _i922;
import 'package:domain_features/core/data/sync/financial_command_remote.dart'
    as _i408;
import 'package:domain_features/core/data/sync/firestore_cache_lifecycle.dart'
    as _i937;
import 'package:domain_features/core/data/sync/firestore_sync_service.dart'
    as _i556;
import 'package:domain_features/core/data/sync/generic_sync_datasource.dart'
    as _i865;
import 'package:domain_features/core/di/financial_functions_module.dart'
    as _i369;
import 'package:domain_features/core/domain/services/financial_write_batch.dart'
    as _i1061;
import 'package:domain_features/core/exchange_rates/currency_conversion_service.dart'
    as _i195;
import 'package:domain_features/core/exchange_rates/exchange_rate_repository.dart'
    as _i104;
import 'package:domain_features/core/location/online_location_access.dart'
    as _i1032;
import 'package:domain_features/core/navigation/coordinator/guideline_task_coordinator.dart'
    as _i618;
import 'package:domain_features/export_domain_features.dart' as _i857;
import 'package:domain_features/features/budget_allocation/presentation/get_x/budget_allocation_controller.dart'
    as _i451;
import 'package:domain_features/features/budget_limit/data/datasources/budget_limit_sync_datasource.dart'
    as _i540;
import 'package:domain_features/features/budget_limit/data/datasources/local/budget_limit_local_datasource.dart'
    as _i585;
import 'package:domain_features/features/budget_limit/data/repositories/budget_limit_repository_impl.dart'
    as _i150;
import 'package:domain_features/features/budget_limit/domain/repositories/budget_limit_repository.dart'
    as _i544;
import 'package:domain_features/features/budget_limit/domain/services/budget_limit_edit_policy.dart'
    as _i998;
import 'package:domain_features/features/budget_limit/domain/usecases/create_budget_limit_usecase.dart'
    as _i77;
import 'package:domain_features/features/budget_limit/domain/usecases/delete_budget_limit_usecase.dart'
    as _i106;
import 'package:domain_features/features/budget_limit/domain/usecases/get_budget_anomalies_usecase.dart'
    as _i464;
import 'package:domain_features/features/budget_limit/domain/usecases/get_budget_insights_usecase.dart'
    as _i206;
import 'package:domain_features/features/budget_limit/domain/usecases/get_budget_limit_stats_usecase.dart'
    as _i743;
import 'package:domain_features/features/budget_limit/domain/usecases/get_budget_over_limit_count_usecase.dart'
    as _i467;
import 'package:domain_features/features/budget_limit/domain/usecases/get_category_average_monthly_spend_usecase.dart'
    as _i393;
import 'package:domain_features/features/budget_limit/domain/usecases/sort_budget_limits_by_progress_usecase.dart'
    as _i37;
import 'package:domain_features/features/budget_limit/domain/usecases/update_budget_limit_orders_usecase.dart'
    as _i256;
import 'package:domain_features/features/budget_limit/domain/usecases/update_budget_limit_usecase.dart'
    as _i829;
import 'package:domain_features/features/budget_limit/presentation/get_x/add_budget_limit_sheet_controller.dart'
    as _i752;
import 'package:domain_features/features/budget_limit/presentation/get_x/budget_limit_controller.dart'
    as _i1003;
import 'package:domain_features/features/category/data/datasources/category_sync_datasource.dart'
    as _i589;
import 'package:domain_features/features/category/data/datasources/local/category_local_datasource.dart'
    as _i547;
import 'package:domain_features/features/category/data/repositories/category_repository_impl.dart'
    as _i658;
import 'package:domain_features/features/category/domain/repositories/category_repository.dart'
    as _i1059;
import 'package:domain_features/features/category/domain/usecases/get_categories_usecase.dart'
    as _i224;
import 'package:domain_features/features/category/domain/usecases/get_category_groups_usecase.dart'
    as _i397;
import 'package:domain_features/features/category/domain/usecases/toggle_category_enabled_usecase.dart'
    as _i110;
import 'package:domain_features/features/category/export_category.dart'
    as _i1041;
import 'package:domain_features/features/category/presentation/get_x/category_settings_controller.dart'
    as _i174;
import 'package:domain_features/features/comment/data/datasources/remote/comment_remote.dart'
    as _i130;
import 'package:domain_features/features/comment/data/repositories/comment_repository_impl.dart'
    as _i536;
import 'package:domain_features/features/comment/domain/repositories/comment_repository.dart'
    as _i670;
import 'package:domain_features/features/comment/presentation/get_x/comment_controller.dart'
    as _i730;
import 'package:domain_features/features/crashlog/data/datasources/remote/crash_log_remote.dart'
    as _i288;
import 'package:domain_features/features/crashlog/data/repositories/crash_log_repository_impl.dart'
    as _i689;
import 'package:domain_features/features/crashlog/domain/repositories/crash_log_repository.dart'
    as _i473;
import 'package:domain_features/features/crashlog/domain/usecases/upload_pending_crash_logs_usecase.dart'
    as _i892;
import 'package:domain_features/features/examples/bloc_simple_page/cubit/simple/simple_cubit.dart'
    as _i691;
import 'package:domain_features/features/examples/bloc_simple_page/cubit/simple/simple_cubit_interface.dart'
    as _i402;
import 'package:domain_features/features/examples/bloc_simple_page/origin/advance/advance_bloc.dart'
    as _i1004;
import 'package:domain_features/features/financial_assistant/domain/usecases/assistant_asset_catalog.dart'
    as _i571;
import 'package:domain_features/features/financial_assistant/domain/usecases/assistant_asset_ledger.dart'
    as _i385;
import 'package:domain_features/features/financial_assistant/domain/usecases/assistant_ledger.dart'
    as _i215;
import 'package:domain_features/features/financial_assistant/domain/usecases/assistant_transfer_ledger.dart'
    as _i996;
import 'package:domain_features/features/financial_assistant/domain/usecases/interpret_assistant_request_usecase.dart'
    as _i312;
import 'package:domain_features/features/financial_assistant/domain/usecases/load_assistant_catalog_usecase.dart'
    as _i433;
import 'package:domain_features/features/financial_assistant/presentation/state/assistant_save_effects.dart'
    as _i799;
import 'package:domain_features/features/firestore/financial_command_cache.dart'
    as _i842;
import 'package:domain_features/features/firestore/financial_command_capture.dart'
    as _i246;
import 'package:domain_features/features/firestore/financial_command_projection.dart'
    as _i454;
import 'package:domain_features/features/firestore/financial_command_sync.dart'
    as _i929;
import 'package:domain_features/features/firestore/financial_data_sync_service.dart'
    as _i963;
import 'package:domain_features/features/firestore/guest_login_prompt_service.dart'
    as _i232;
import 'package:domain_features/features/guideline/guideline_controller.dart'
    as _i128;
import 'package:domain_features/features/liability/data/datasources/liability_sync_datasource.dart'
    as _i622;
import 'package:domain_features/features/liability/data/datasources/local/liability_local_datasource.dart'
    as _i783;
import 'package:domain_features/features/liability/data/repositories/liability_repository_impl.dart'
    as _i230;
import 'package:domain_features/features/liability/domain/repositories/liability_repository.dart'
    as _i813;
import 'package:domain_features/features/liability/domain/usecases/create_liability_usecase.dart'
    as _i805;
import 'package:domain_features/features/liability/domain/usecases/delete_liability_usecase.dart'
    as _i610;
import 'package:domain_features/features/liability/domain/usecases/get_liability_balances_usecase.dart'
    as _i663;
import 'package:domain_features/features/liability/domain/usecases/get_liability_categories_usecase.dart'
    as _i613;
import 'package:domain_features/features/liability/domain/usecases/record_liability_payment_usecase.dart'
    as _i941;
import 'package:domain_features/features/liability/domain/usecases/schedule_liability_reminders_usecase.dart'
    as _i934;
import 'package:domain_features/features/liability/domain/usecases/update_liability_category_usecase.dart'
    as _i463;
import 'package:domain_features/features/liability/presentation/get_x/add_liability_sheet_controller.dart'
    as _i1007;
import 'package:domain_features/features/liability/presentation/get_x/borrow_form_controller.dart'
    as _i630;
import 'package:domain_features/features/liability/presentation/get_x/lend_form_controller.dart'
    as _i198;
import 'package:domain_features/features/liability/presentation/get_x/liability_list_controller.dart'
    as _i971;
import 'package:domain_features/features/notification/domain/usecases/check_audit_reminder_usecase.dart'
    as _i340;
import 'package:domain_features/features/notification/domain/usecases/check_budget_threshold_usecase.dart'
    as _i390;
import 'package:domain_features/features/notification/domain/usecases/check_cloud_backup_reminder_usecase.dart'
    as _i575;
import 'package:domain_features/features/notification/notification_service.dart'
    as _i483;
import 'package:domain_features/features/profile/data/datasources/account_settings_sync_datasource.dart'
    as _i902;
import 'package:domain_features/features/profile/data/datasources/local/profile_group_preference_datasource.dart'
    as _i950;
import 'package:domain_features/features/profile/data/datasources/local/profile_local_datasource.dart'
    as _i755;
import 'package:domain_features/features/profile/data/repositories/profile_repository_impl.dart'
    as _i609;
import 'package:domain_features/features/profile/data/services/account_settings_sync.dart'
    as _i259;
import 'package:domain_features/features/profile/domain/repositories/profile_repository.dart'
    as _i270;
import 'package:domain_features/features/profile/domain/usecases/get_profile_settings_usecase.dart'
    as _i569;
import 'package:domain_features/features/profile/domain/usecases/update_profile_settings_usecase.dart'
    as _i220;
import 'package:domain_features/features/profile/presentation/actions/profile_account_actions.dart'
    as _i189;
import 'package:domain_features/features/profile/presentation/actions/profile_app_actions.dart'
    as _i237;
import 'package:domain_features/features/profile/presentation/actions/profile_device_actions.dart'
    as _i67;
import 'package:domain_features/features/profile/presentation/actions/profile_onboarding_actions.dart'
    as _i750;
import 'package:domain_features/features/profile/presentation/actions/profile_settings_actions.dart'
    as _i470;
import 'package:domain_features/features/profile/presentation/get_x/currency_selection_controller.dart'
    as _i429;
import 'package:domain_features/features/profile/presentation/get_x/profile_controller.dart'
    as _i920;
import 'package:domain_features/features/profile/presentation/get_x/profile_groups_controller.dart'
    as _i954;
import 'package:domain_features/features/profile/user_level/domain/usecases/get_user_level_status_usecase.dart'
    as _i973;
import 'package:domain_features/features/profile/user_level/presentation/get_x/user_level_controller.dart'
    as _i811;
import 'package:domain_features/features/reconciliation/data/datasources/local/reconciliation_local_datasource.dart'
    as _i896;
import 'package:domain_features/features/reconciliation/data/datasources/reconciliation_sync_datasource.dart'
    as _i945;
import 'package:domain_features/features/reconciliation/data/repositories/reconciliation_repository_impl.dart'
    as _i513;
import 'package:domain_features/features/reconciliation/domain/repositories/reconciliation_repository.dart'
    as _i944;
import 'package:domain_features/features/reconciliation/domain/usecases/get_reconciliation_availability_usecase.dart'
    as _i29;
import 'package:domain_features/features/reconciliation/domain/usecases/get_reconciliation_history_usecase.dart'
    as _i446;
import 'package:domain_features/features/reconciliation/domain/usecases/perform_reconciliation_usecase.dart'
    as _i804;
import 'package:domain_features/features/reconciliation/domain/usecases/undo_reconciliation_usecase.dart'
    as _i196;
import 'package:domain_features/features/reconciliation/presentation/actions/reconciliation_effects.dart'
    as _i494;
import 'package:domain_features/features/reconciliation/presentation/actions/reconciliation_entry_guard.dart'
    as _i592;
import 'package:domain_features/features/reconciliation/presentation/actions/reconciliation_record_actions.dart'
    as _i384;
import 'package:domain_features/features/reconciliation/presentation/get_x/reconciliation_controller.dart'
    as _i1051;
import 'package:domain_features/features/report/domain/usecases/generate_ai_financial_advice_usecase.dart'
    as _i436;
import 'package:domain_features/features/report/domain/usecases/get_category_spending_usecase.dart'
    as _i169;
import 'package:domain_features/features/report/domain/usecases/get_financial_runway_usecase.dart'
    as _i701;
import 'package:domain_features/features/report/domain/usecases/get_investment_trend_usecase.dart'
    as _i229;
import 'package:domain_features/features/report/domain/usecases/get_liability_trend_usecase.dart'
    as _i768;
import 'package:domain_features/features/report/domain/usecases/get_trend_data_usecase.dart'
    as _i951;
import 'package:domain_features/features/report/presentation/actions/report_advice_access.dart'
    as _i56;
import 'package:domain_features/features/report/presentation/actions/report_chart_queries.dart'
    as _i400;
import 'package:domain_features/features/report/presentation/actions/report_overview_queries.dart'
    as _i418;
import 'package:domain_features/features/report/presentation/get_x/quick_edit_transaction_sheet_controller.dart'
    as _i917;
import 'package:domain_features/features/report/presentation/get_x/report_controller.dart'
    as _i353;
import 'package:domain_features/features/transaction/data/datasources/local/transaction_local_datasource.dart'
    as _i648;
import 'package:domain_features/features/transaction/data/datasources/transaction_sync_datasource.dart'
    as _i784;
import 'package:domain_features/features/transaction/data/repositories/transaction_repository_impl.dart'
    as _i1033;
import 'package:domain_features/features/transaction/domain/repositories/transaction_repository.dart'
    as _i1027;
import 'package:domain_features/features/transaction/domain/services/reconciled_period_lock.dart'
    as _i179;
import 'package:domain_features/features/transaction/domain/services/transaction_legs.dart'
    as _i347;
import 'package:domain_features/features/transaction/domain/usecases/create_investment_transaction_usecase.dart'
    as _i240;
import 'package:domain_features/features/transaction/domain/usecases/create_transaction_batch_usecase.dart'
    as _i109;
import 'package:domain_features/features/transaction/domain/usecases/create_transaction_usecase.dart'
    as _i28;
import 'package:domain_features/features/transaction/domain/usecases/create_wallet_transfer_usecase.dart'
    as _i955;
import 'package:domain_features/features/transaction/domain/usecases/delete_transaction_usecase.dart'
    as _i455;
import 'package:domain_features/features/transaction/domain/usecases/get_monthly_cash_flow_usecase.dart'
    as _i895;
import 'package:domain_features/features/transaction/domain/usecases/get_monthly_recurring_match_usecase.dart'
    as _i419;
import 'package:domain_features/features/transaction/domain/usecases/parse_quick_entry_usecase.dart'
    as _i121;
import 'package:domain_features/features/transaction/domain/usecases/parse_smart_entry_usecase.dart'
    as _i263;
import 'package:domain_features/features/transaction/domain/usecases/update_transaction_usecase.dart'
    as _i756;
import 'package:domain_features/features/transaction/presentation/get_x/category_selection_controller.dart'
    as _i615;
import 'package:domain_features/features/transaction/presentation/get_x/expense_form_controller.dart'
    as _i754;
import 'package:domain_features/features/transaction/presentation/get_x/income_form_controller.dart'
    as _i594;
import 'package:domain_features/features/transaction/presentation/get_x/investment_form_controller.dart'
    as _i135;
import 'package:domain_features/features/transaction/presentation/get_x/quick_entry_analytics.dart'
    as _i305;
import 'package:domain_features/features/transaction/presentation/get_x/quick_entry_batch_committer.dart'
    as _i985;
import 'package:domain_features/features/transaction/presentation/get_x/quick_entry_handler.dart'
    as _i1040;
import 'package:domain_features/features/transaction/presentation/get_x/quick_entry_parser.dart'
    as _i1005;
import 'package:domain_features/features/transaction/presentation/get_x/transaction_controller.dart'
    as _i700;
import 'package:domain_features/features/wallet/data/datasources/local/wallet_local_datasource.dart'
    as _i1058;
import 'package:domain_features/features/wallet/data/datasources/wallet_sync_datasource.dart'
    as _i156;
import 'package:domain_features/features/wallet/data/repositories/wallet_repository_impl.dart'
    as _i590;
import 'package:domain_features/features/wallet/domain/repositories/wallet_repository.dart'
    as _i572;
import 'package:domain_features/features/wallet/domain/services/emergency_fund_access.dart'
    as _i427;
import 'package:domain_features/features/wallet/domain/services/wallet_ledger.dart'
    as _i430;
import 'package:domain_features/features/wallet/domain/usecases/get_wallet_balances_usecase.dart'
    as _i167;
import 'package:domain_features/features/wallet/domain/usecases/get_wallet_book_balance_usecase.dart'
    as _i105;
import 'package:domain_features/features/wallet/domain/usecases/load_wallet_overview_usecase.dart'
    as _i591;
import 'package:domain_features/features/wallet/export_wallet.dart' as _i570;
import 'package:domain_features/features/wallet/presentation/get_x/add_investment_sheet_controller.dart'
    as _i797;
import 'package:domain_features/features/wallet/presentation/get_x/add_liquid_sheet_controller.dart'
    as _i95;
import 'package:domain_features/features/wallet/presentation/get_x/wallet_change_effects.dart'
    as _i606;
import 'package:domain_features/features/wallet/presentation/get_x/wallet_controller.dart'
    as _i231;
import 'package:injectable/injectable.dart' as _i526;
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart'
    as _i161;
import 'package:shared_preferences/shared_preferences.dart' as _i460;
import 'package:theme/export_theme.dart' as _i345;

class DomainFeaturesPackageModule extends _i526.MicroPackageModule {
// initializes the registration of main-scope dependencies inside of GetIt
  @override
  _i687.FutureOr<void> init(_i526.GetItHelper gh) {
    final financialFunctionsModule = _$FinancialFunctionsModule();
    gh.factory<_i917.QuickEditTransactionSheetController>(
        () => _i917.QuickEditTransactionSheetController());
    gh.lazySingleton<_i866.AiAdviceCacheDataSource>(
        () => _i866.AiAdviceCacheDataSource());
    gh.lazySingleton<_i809.FirebaseFunctions>(
        () => financialFunctionsModule.financialFunctions);
    gh.lazySingleton<_i1061.FinancialWriteBatch>(
        () => _i1061.FinancialWriteBatch());
    gh.lazySingleton<_i585.BudgetLimitLocalDataSource>(
        () => _i585.BudgetLimitLocalDataSource());
    gh.lazySingleton<_i37.SortBudgetLimitsByProgressUseCase>(
        () => _i37.SortBudgetLimitsByProgressUseCase());
    gh.lazySingleton<_i547.CategoryLocalDataSource>(
        () => _i547.CategoryLocalDataSource());
    gh.lazySingleton<_i1004.AdvanceBloc>(
      () => _i1004.AdvanceBloc(),
      dispose: (i) => i.close(),
    );
    gh.lazySingleton<_i842.FinancialCommandCache>(
        () => _i842.FinancialCommandCache());
    gh.lazySingleton<_i454.FinancialCommandProjection>(
        () => _i454.FinancialCommandProjection());
    gh.lazySingleton<_i783.LiabilityLocalDatasource>(
        () => _i783.LiabilityLocalDatasource());
    gh.lazySingleton<_i483.NotificationService>(
        () => _i483.NotificationService());
    gh.lazySingleton<_i950.ProfileGroupPreferenceDataSource>(
        () => _i950.ProfileGroupPreferenceDataSource());
    gh.lazySingleton<_i896.ReconciliationLocalDataSource>(
        () => _i896.ReconciliationLocalDataSource());
    gh.lazySingleton<_i648.TransactionLocalDataSource>(
        () => _i648.TransactionLocalDataSource());
    gh.lazySingleton<_i1058.WalletLocalDataSource>(
        () => _i1058.WalletLocalDataSource());
    gh.lazySingleton<_i934.ScheduleLiabilityRemindersUseCase>(() =>
        _i934.ScheduleLiabilityRemindersUseCase(
            gh<_i483.NotificationService>()));
    gh.factory<_i305.QuickEntryAnalytics>(
        () => _i305.QuickEntryAnalytics(gh<_i54.CcAnalytics>()));
    gh.lazySingleton<_i130.CommentRemote>(
        () => _i130.CommentRemote(gh<_i361.Dio>(instanceName: 'baseDio')));
    gh.lazySingleton<_i195.CurrencyConversionService>(() =>
        _i195.CurrencyConversionService(gh<_i104.ExchangeRateRepository>()));
    gh.factory<_i429.CurrencySelectionController>(() =>
        _i429.CurrencySelectionController(
            gh<_i195.CurrencyConversionService>()));
    gh.lazySingleton<_i402.SimpleCubitInterface>(
      () => _i691.SimpleCubit(),
      dispose: (i) => i.close(),
    );
    gh.lazySingleton<_i556.FirestoreSyncService>(
        () => _i556.FirestoreSyncService(
              gh<_i937.FirestoreCacheLifecycle>(),
              gh<_i929.FinancialCommandSync>(),
              gh<_i922.FinancialAccountDeletion>(),
            ));
    gh.factory<_i1032.OnlineLocationAccess>(() => _i1032.OnlineLocationAccess(
          gh<_i54.CcLocationService>(),
          gh<_i161.InternetConnection>(),
        ));
    gh.factory<_i67.ProfileDeviceActions>(() => _i67.ProfileDeviceActions(
          gh<_i483.NotificationService>(),
          gh<_i345.ThemeProvider>(),
          gh<_i54.CcDeviceInfoService>(),
        ));
    gh.lazySingleton<_i246.FinancialCommandCapture>(
        () => _i246.FinancialCommandCapture(gh<_i842.FinancialCommandCache>()));
    gh.lazySingleton<_i288.CrashLogRemote>(
        () => _i288.CrashLogRemote(gh<_i361.Dio>(instanceName: 'baseDio')));
    gh.lazySingleton<_i688.AccountCleanupDiagnostics>(
        () => _i688.AccountCleanupDiagnostics(gh<_i54.CcCrashReporter>()));
    gh.lazySingleton<_i232.GuestLoginPromptService>(
        () => _i232.GuestLoginPromptService(
              gh<_i727.SessionContract>(),
              gh<_i727.AuthCoordinator>(),
            ));
    gh.factory<_i606.WalletChangeEffects>(() => _i606.WalletChangeEffects(
          gh<_i953.FinancialRefreshProvider>(),
          gh<_i373.GuidelineProvider>(),
          gh<_i232.GuestLoginPromptService>(),
        ));
    gh.lazySingleton<_i857.CommentRepository>(() => _i536.CommentRepositoryImpl(
          remote: gh<_i130.CommentRemote>(),
          crashReporter: gh<_i54.CcCrashReporter>(),
        ));
    gh.lazySingleton<_i408.FinancialCommandRemote>(() =>
        _i408.FinancialCommandRemote(gh<_i937.FirestoreCacheLifecycle>()));
    gh.factory<_i954.ProfileGroupsController>(() =>
        _i954.ProfileGroupsController(
            gh<_i950.ProfileGroupPreferenceDataSource>()));
    gh.lazySingleton<_i306.AiFallbackPreferenceDataSource>(
        () => _i306.AiFallbackPreferenceDataSource(
              gh<_i563.AiQuickEntryConfigRepository>(),
              gh<_i54.CcAppAttestation>(),
            ));
    gh.factory<_i865.GenericSyncDataSource>(() => _i865.GenericSyncDataSource(
          gh<_i556.FirestoreSyncService>(),
          gh<_i727.SessionContract>(),
          gh<String>(),
        ));
    gh.lazySingleton<_i755.ProfileLocalDataSource>(
        () => _i755.ProfileLocalDataSource(
              gh<_i54.CcLocationService>(),
              gh<_i161.InternetConnection>(),
              gh<_i195.CurrencyConversionService>(),
            ));
    gh.factory<_i540.BudgetLimitSyncDataSource>(
        () => _i540.BudgetLimitSyncDataSource(
              gh<_i556.FirestoreSyncService>(),
              gh<_i727.SessionContract>(),
            ));
    gh.factory<_i589.CategorySyncDataSource>(() => _i589.CategorySyncDataSource(
          gh<_i556.FirestoreSyncService>(),
          gh<_i727.SessionContract>(),
        ));
    gh.factory<_i622.LiabilitySyncDatasource>(
        () => _i622.LiabilitySyncDatasource(
              gh<_i556.FirestoreSyncService>(),
              gh<_i727.SessionContract>(),
            ));
    gh.factory<_i902.AccountSettingsSyncDataSource>(
        () => _i902.AccountSettingsSyncDataSource(
              gh<_i556.FirestoreSyncService>(),
              gh<_i727.SessionContract>(),
            ));
    gh.factory<_i945.ReconciliationSyncDataSource>(
        () => _i945.ReconciliationSyncDataSource(
              gh<_i556.FirestoreSyncService>(),
              gh<_i727.SessionContract>(),
            ));
    gh.factory<_i156.WalletSyncDataSource>(() => _i156.WalletSyncDataSource(
          gh<_i556.FirestoreSyncService>(),
          gh<_i727.SessionContract>(),
        ));
    gh.factory<_i237.ProfileAppActions>(() => _i237.ProfileAppActions(
          gh<_i306.AiFallbackPreferenceDataSource>(),
          gh<_i54.CcFeedbackReporter>(),
        ));
    gh.factory<_i784.TransactionSyncDataSource>(
        () => _i784.TransactionSyncDataSource(
              gh<_i556.FirestoreSyncService>(),
              gh<_i727.SessionContract>(),
            ));
    gh.lazySingleton<_i473.CrashLogRepository>(
        () => _i689.CrashLogRepositoryImpl(gh<_i288.CrashLogRemote>()));
    gh.lazySingleton<_i937.FirestoreCacheLifecycle>(
        () => _i937.FirestoreCacheLifecycle(
              gh<_i460.SharedPreferences>(),
              gh<_i688.AccountCleanupDiagnostics>(),
            ));
    gh.lazySingleton<_i892.UploadPendingCrashLogsUseCase>(() =>
        _i892.UploadPendingCrashLogsUseCase(gh<_i473.CrashLogRepository>()));
    gh.lazySingleton<_i922.FinancialAccountDeletion>(
        () => _i922.FinancialAccountDeletion(
              gh<_i408.FinancialCommandRemote>(),
              gh<_i809.FirebaseFunctions>(),
            ));
    gh.factory<_i730.CommentController>(
        () => _i730.CommentController(gh<_i670.CommentRepository>()));
    gh.factory<_i312.InterpretAssistantRequestUseCase>(
        () => _i312.InterpretAssistantRequestUseCase(
              gh<_i306.AiFallbackPreferenceDataSource>(),
              gh<_i54.CcAiClient>(),
            ));
    gh.lazySingleton<_i259.AccountSettingsSync>(() => _i259.AccountSettingsSync(
          gh<_i902.AccountSettingsSyncDataSource>(),
          gh<_i727.SessionContract>(),
          gh<_i953.FinancialRefreshProvider>(),
        ));
    gh.lazySingleton<_i929.FinancialCommandSync>(
        () => _i929.FinancialCommandSync(
              gh<_i408.FinancialCommandRemote>(),
              gh<_i842.FinancialCommandCache>(),
              gh<_i246.FinancialCommandCapture>(),
              gh<_i454.FinancialCommandProjection>(),
              gh<_i1061.FinancialWriteBatch>(),
            ));
    gh.lazySingleton<_i963.FinancialDataSyncService>(
        () => _i963.FinancialDataSyncService(
              gh<_i556.FirestoreSyncService>(),
              gh<_i727.SessionContract>(),
              gh<_i161.InternetConnection>(),
              gh<_i156.WalletSyncDataSource>(),
              gh<_i784.TransactionSyncDataSource>(),
              gh<_i540.BudgetLimitSyncDataSource>(),
              gh<_i945.ReconciliationSyncDataSource>(),
              gh<_i589.CategorySyncDataSource>(),
              gh<_i622.LiabilitySyncDatasource>(),
              gh<_i953.FinancialRefreshProvider>(),
              gh<_i259.AccountSettingsSync>(),
            ));
    gh.factory<_i189.ProfileAccountActions>(() => _i189.ProfileAccountActions(
          gh<_i727.SessionContract>(),
          gh<_i846.AuthRepository>(),
          gh<_i308.DeleteAccountUseCase>(),
          gh<_i963.FinancialDataSyncService>(),
          gh<_i727.AuthCoordinator>(),
        ));
    gh.lazySingleton<_i544.BudgetLimitRepository>(
        () => _i150.BudgetLimitRepositoryImpl(
              crashReporter: gh<_i54.CcCrashReporter>(),
              local: gh<_i585.BudgetLimitLocalDataSource>(),
              syncService: gh<_i963.FinancialDataSyncService>(),
            ));
    gh.lazySingleton<_i944.ReconciliationRepository>(
        () => _i513.ReconciliationRepositoryImpl(
              crashReporter: gh<_i54.CcCrashReporter>(),
              local: gh<_i896.ReconciliationLocalDataSource>(),
              syncService: gh<_i963.FinancialDataSyncService>(),
            ));
    gh.lazySingleton<_i572.WalletRepository>(() => _i590.WalletRepositoryImpl(
          crashReporter: gh<_i54.CcCrashReporter>(),
          local: gh<_i1058.WalletLocalDataSource>(),
          sync: gh<_i156.WalletSyncDataSource>(),
          syncService: gh<_i963.FinancialDataSyncService>(),
        ));
    gh.lazySingleton<_i1059.CategoryRepository>(
        () => _i658.CategoryRepositoryImpl(
              crashReporter: gh<_i54.CcCrashReporter>(),
              local: gh<_i547.CategoryLocalDataSource>(),
              syncService: gh<_i963.FinancialDataSyncService>(),
            ));
    gh.lazySingleton<_i77.CreateBudgetLimitUseCase>(
        () => _i77.CreateBudgetLimitUseCase(gh<_i544.BudgetLimitRepository>()));
    gh.lazySingleton<_i106.DeleteBudgetLimitUseCase>(() =>
        _i106.DeleteBudgetLimitUseCase(gh<_i544.BudgetLimitRepository>()));
    gh.lazySingleton<_i256.UpdateBudgetLimitOrdersUseCase>(() =>
        _i256.UpdateBudgetLimitOrdersUseCase(
            gh<_i544.BudgetLimitRepository>()));
    gh.lazySingleton<_i446.GetReconciliationHistoryUseCase>(() =>
        _i446.GetReconciliationHistoryUseCase(
            gh<_i944.ReconciliationRepository>()));
    gh.lazySingleton<_i813.LiabilityRepository>(
        () => _i230.LiabilityRepositoryImpl(
              crashReporter: gh<_i54.CcCrashReporter>(),
              local: gh<_i783.LiabilityLocalDatasource>(),
              syncService: gh<_i963.FinancialDataSyncService>(),
            ));
    gh.lazySingleton<_i270.ProfileRepository>(() => _i609.ProfileRepositoryImpl(
          local: gh<_i755.ProfileLocalDataSource>(),
          syncService: gh<_i963.FinancialDataSyncService>(),
        ));
    gh.factory<_i179.ReconciledPeriodLock>(
        () => _i179.ReconciledPeriodLock(gh<_i944.ReconciliationRepository>()));
    gh.lazySingleton<_i857.TransactionRepository>(
        () => _i1033.TransactionRepositoryImpl(
              crashReporter: gh<_i54.CcCrashReporter>(),
              local: gh<_i648.TransactionLocalDataSource>(),
              syncService: gh<_i857.FinancialDataSyncService>(),
            ));
    gh.lazySingleton<_i196.UndoReconciliationUseCase>(
        () => _i196.UndoReconciliationUseCase(
              gh<_i944.ReconciliationRepository>(),
              gh<_i1027.TransactionRepository>(),
              gh<_i1061.FinancialWriteBatch>(),
            ));
    gh.factory<_i29.GetReconciliationAvailabilityUseCase>(
        () => _i29.GetReconciliationAvailabilityUseCase(
              gh<_i270.ProfileRepository>(),
              gh<_i944.ReconciliationRepository>(),
            ));
    gh.lazySingleton<_i610.DeleteLiabilityUseCase>(
        () => _i610.DeleteLiabilityUseCase(
              gh<_i813.LiabilityRepository>(),
              gh<_i1027.TransactionRepository>(),
              gh<_i179.ReconciledPeriodLock>(),
            ));
    gh.lazySingleton<_i340.CheckAuditReminderUseCase>(
        () => _i340.CheckAuditReminderUseCase(
              gh<_i270.ProfileRepository>(),
              gh<_i29.GetReconciliationAvailabilityUseCase>(),
              gh<_i483.NotificationService>(),
            ));
    gh.factory<_i430.WalletLedger>(() => _i430.WalletLedger(
          gh<_i1027.TransactionRepository>(),
          gh<_i195.CurrencyConversionService>(),
          gh<_i179.ReconciledPeriodLock>(),
          gh<_i1061.FinancialWriteBatch>(),
        ));
    gh.factory<_i676.RecordCurrencyRebaser>(() => _i676.RecordCurrencyRebaser(
          gh<_i813.LiabilityRepository>(),
          gh<_i544.BudgetLimitRepository>(),
          gh<_i944.ReconciliationRepository>(),
          gh<_i195.CurrencyConversionService>(),
        ));
    gh.lazySingleton<_i169.GetCategorySpendingUseCase>(
        () => _i169.GetCategorySpendingUseCase(
              gh<_i1027.TransactionRepository>(),
              gh<_i1059.CategoryRepository>(),
              gh<_i195.CurrencyConversionService>(),
            ));
    gh.lazySingleton<_i951.GetTrendDataUseCase>(() => _i951.GetTrendDataUseCase(
          gh<_i1027.TransactionRepository>(),
          gh<_i1059.CategoryRepository>(),
        ));
    gh.lazySingleton<_i224.GetCategoriesUseCase>(
        () => _i224.GetCategoriesUseCase(gh<_i1059.CategoryRepository>()));
    gh.lazySingleton<_i397.GetCategoryGroupsUseCase>(
        () => _i397.GetCategoryGroupsUseCase(gh<_i1059.CategoryRepository>()));
    gh.lazySingleton<_i110.ToggleCategoryEnabledUseCase>(() =>
        _i110.ToggleCategoryEnabledUseCase(gh<_i1059.CategoryRepository>()));
    gh.lazySingleton<_i167.GetWalletBalancesUseCase>(
        () => _i167.GetWalletBalancesUseCase(
              gh<_i572.WalletRepository>(),
              gh<_i1027.TransactionRepository>(),
              gh<_i195.CurrencyConversionService>(),
            ));
    gh.lazySingleton<_i105.GetWalletBookBalanceUseCase>(
        () => _i105.GetWalletBookBalanceUseCase(
              gh<_i572.WalletRepository>(),
              gh<_i1027.TransactionRepository>(),
              gh<_i195.CurrencyConversionService>(),
            ));
    gh.factory<_i750.ProfileOnboardingActions>(
        () => _i750.ProfileOnboardingActions(
              gh<_i1041.ToggleCategoryEnabledUseCase>(),
              gh<_i953.FinancialRefreshProvider>(),
              gh<_i373.GuidelineProvider>(),
              gh<_i618.GuidelineTaskCoordinator>(),
            ));
    gh.lazySingleton<_i569.GetProfileSettingsUseCase>(
        () => _i569.GetProfileSettingsUseCase(gh<_i270.ProfileRepository>()));
    gh.lazySingleton<_i220.UpdateProfileSettingsUseCase>(() =>
        _i220.UpdateProfileSettingsUseCase(gh<_i270.ProfileRepository>()));
    gh.lazySingleton<_i575.CheckCloudBackupReminderUseCase>(
        () => _i575.CheckCloudBackupReminderUseCase(
              gh<_i270.ProfileRepository>(),
              gh<_i727.SessionContract>(),
              gh<_i483.NotificationService>(),
            ));
    gh.lazySingleton<_i743.GetBudgetLimitStatsUseCase>(
        () => _i743.GetBudgetLimitStatsUseCase(
              gh<_i544.BudgetLimitRepository>(),
              gh<_i1027.TransactionRepository>(),
              gh<_i1059.CategoryRepository>(),
              gh<_i195.CurrencyConversionService>(),
            ));
    gh.factory<_i347.TransactionLegs>(() => _i347.TransactionLegs(
          gh<_i1027.TransactionRepository>(),
          gh<_i195.CurrencyConversionService>(),
          gh<_i179.ReconciledPeriodLock>(),
        ));
    gh.factory<_i700.TransactionController>(() => _i700.TransactionController(
          gh<_i570.GetWalletBalancesUseCase>(),
          gh<_i570.WalletRepository>(),
          gh<_i136.UserLevelProvider>(),
          gh<_i953.FinancialRefreshProvider>(),
          gh<_i789.NavigationBarVisibilityProvider>(),
        ));
    gh.lazySingleton<_i463.UpdateLiabilityCategoryUseCase>(() =>
        _i463.UpdateLiabilityCategoryUseCase(gh<_i813.LiabilityRepository>()));
    gh.lazySingleton<_i973.GetUserLevelStatusUseCase>(
        () => _i973.GetUserLevelStatusUseCase(
              gh<_i446.GetReconciliationHistoryUseCase>(),
              gh<_i544.BudgetLimitRepository>(),
              gh<_i1027.TransactionRepository>(),
              gh<_i270.ProfileRepository>(),
            ));
    gh.lazySingleton<_i393.GetCategoryAverageMonthlySpendUseCase>(() =>
        _i393.GetCategoryAverageMonthlySpendUseCase(
            gh<_i1027.TransactionRepository>()));
    gh.lazySingleton<_i229.GetInvestmentTrendUseCase>(() =>
        _i229.GetInvestmentTrendUseCase(gh<_i1027.TransactionRepository>()));
    gh.lazySingleton<_i768.GetLiabilityTrendUseCase>(() =>
        _i768.GetLiabilityTrendUseCase(gh<_i1027.TransactionRepository>()));
    gh.lazySingleton<_i895.GetMonthlyCashFlowUseCase>(() =>
        _i895.GetMonthlyCashFlowUseCase(gh<_i1027.TransactionRepository>()));
    gh.lazySingleton<_i419.GetMonthlyRecurringMatchUseCase>(() =>
        _i419.GetMonthlyRecurringMatchUseCase(
            gh<_i1027.TransactionRepository>()));
    gh.factory<_i998.BudgetLimitEditPolicy>(
        () => _i998.BudgetLimitEditPolicy(gh<_i1027.TransactionRepository>()));
    gh.lazySingleton<_i663.GetLiabilityBalancesUseCase>(
        () => _i663.GetLiabilityBalancesUseCase(
              gh<_i813.LiabilityRepository>(),
              gh<_i1027.TransactionRepository>(),
              gh<_i1059.CategoryRepository>(),
            ));
    gh.lazySingleton<_i811.UserLevelController>(
        () => _i811.UserLevelController(gh<_i973.GetUserLevelStatusUseCase>()));
    gh.lazySingleton<_i121.ParseQuickEntryUseCase>(
        () => _i121.ParseQuickEntryUseCase(
              gh<_i224.GetCategoriesUseCase>(),
              gh<_i572.WalletRepository>(),
            ));
    gh.factory<_i615.CategorySelectionController>(() =>
        _i615.CategorySelectionController(gh<_i224.GetCategoriesUseCase>()));
    gh.lazySingleton<_i464.GetBudgetAnomaliesUseCase>(
        () => _i464.GetBudgetAnomaliesUseCase(
              gh<_i743.GetBudgetLimitStatsUseCase>(),
              gh<_i1027.TransactionRepository>(),
            ));
    gh.factory<_i591.LoadWalletOverviewUseCase>(
        () => _i591.LoadWalletOverviewUseCase(
              gh<_i572.WalletRepository>(),
              gh<_i1059.CategoryRepository>(),
              gh<_i569.GetProfileSettingsUseCase>(),
            ));
    gh.lazySingleton<_i467.GetBudgetOverLimitCountUseCase>(
        () => _i467.GetBudgetOverLimitCountUseCase(
              gh<_i544.BudgetLimitRepository>(),
              gh<_i1027.TransactionRepository>(),
            ));
    gh.factory<_i592.ReconciliationEntryGuard>(() =>
        _i592.ReconciliationEntryGuard(
            gh<_i29.GetReconciliationAvailabilityUseCase>()));
    gh.lazySingleton<_i206.GetBudgetInsightsUseCase>(
        () => _i206.GetBudgetInsightsUseCase(
              gh<_i743.GetBudgetLimitStatsUseCase>(),
              gh<_i895.GetMonthlyCashFlowUseCase>(),
              gh<_i464.GetBudgetAnomaliesUseCase>(),
            ));
    gh.lazySingleton<_i390.CheckBudgetThresholdUseCase>(
        () => _i390.CheckBudgetThresholdUseCase(
              gh<_i743.GetBudgetLimitStatsUseCase>(),
              gh<_i483.NotificationService>(),
            ));
    gh.lazySingleton<_i128.GuidelineController>(() => _i128.GuidelineController(
          gh<_i136.UserLevelProvider>(),
          gh<_i572.WalletRepository>(),
          gh<_i663.GetLiabilityBalancesUseCase>(),
        ));
    gh.lazySingleton<_i62.BookCurrencyAligner>(() => _i62.BookCurrencyAligner(
          gh<_i572.WalletRepository>(),
          gh<_i1027.TransactionRepository>(),
          gh<_i430.WalletLedger>(),
          gh<_i195.CurrencyConversionService>(),
          gh<_i676.RecordCurrencyRebaser>(),
        ));
    gh.lazySingleton<_i240.CreateInvestmentTransactionUseCase>(
        () => _i240.CreateInvestmentTransactionUseCase(
              gh<_i1027.TransactionRepository>(),
              gh<_i572.WalletRepository>(),
              gh<_i105.GetWalletBookBalanceUseCase>(),
              gh<_i195.CurrencyConversionService>(),
            ));
    gh.lazySingleton<_i28.CreateTransactionUseCase>(
        () => _i28.CreateTransactionUseCase(
              gh<_i1027.TransactionRepository>(),
              gh<_i572.WalletRepository>(),
              gh<_i105.GetWalletBookBalanceUseCase>(),
              gh<_i195.CurrencyConversionService>(),
            ));
    gh.lazySingleton<_i955.CreateWalletTransferUseCase>(
        () => _i955.CreateWalletTransferUseCase(
              gh<_i1027.TransactionRepository>(),
              gh<_i572.WalletRepository>(),
              gh<_i105.GetWalletBookBalanceUseCase>(),
              gh<_i195.CurrencyConversionService>(),
            ));
    gh.lazySingleton<_i263.ParseSmartEntryUseCase>(
        () => _i263.ParseSmartEntryUseCase(
              gh<_i224.GetCategoriesUseCase>(),
              gh<_i195.CurrencyConversionService>(),
              gh<_i54.CcAiClient>(),
              gh<_i572.WalletRepository>(),
              gh<_i306.AiFallbackPreferenceDataSource>(),
            ));
    gh.lazySingleton<_i613.GetLiabilityCategoriesUseCase>(() =>
        _i613.GetLiabilityCategoriesUseCase(gh<_i1041.GetCategoriesUseCase>()));
    gh.factory<_i494.ReconciliationEffects>(() => _i494.ReconciliationEffects(
          gh<_i340.CheckAuditReminderUseCase>(),
          gh<_i953.FinancialRefreshProvider>(),
        ));
    gh.lazySingleton<_i756.UpdateTransactionUseCase>(
        () => _i756.UpdateTransactionUseCase(
              gh<_i1027.TransactionRepository>(),
              gh<_i572.WalletRepository>(),
              gh<_i105.GetWalletBookBalanceUseCase>(),
              gh<_i195.CurrencyConversionService>(),
              gh<_i347.TransactionLegs>(),
            ));
    gh.lazySingleton<_i804.PerformReconciliationUseCase>(
        () => _i804.PerformReconciliationUseCase(
              gh<_i167.GetWalletBalancesUseCase>(),
              gh<_i1027.TransactionRepository>(),
              gh<_i944.ReconciliationRepository>(),
              gh<_i29.GetReconciliationAvailabilityUseCase>(),
              gh<_i1061.FinancialWriteBatch>(),
            ));
    gh.lazySingleton<_i829.UpdateBudgetLimitUseCase>(
        () => _i829.UpdateBudgetLimitUseCase(
              gh<_i544.BudgetLimitRepository>(),
              gh<_i998.BudgetLimitEditPolicy>(),
            ));
    gh.factory<_i174.CategorySettingsController>(
        () => _i174.CategorySettingsController(
              gh<_i397.GetCategoryGroupsUseCase>(),
              gh<_i224.GetCategoriesUseCase>(),
              gh<_i110.ToggleCategoryEnabledUseCase>(),
              gh<_i569.GetProfileSettingsUseCase>(),
              gh<_i220.UpdateProfileSettingsUseCase>(),
              gh<_i373.GuidelineProvider>(),
            ));
    gh.factory<_i470.ProfileSettingsActions>(() => _i470.ProfileSettingsActions(
          gh<_i569.GetProfileSettingsUseCase>(),
          gh<_i220.UpdateProfileSettingsUseCase>(),
          gh<_i67.ProfileDeviceActions>(),
          gh<_i429.CurrencySelectionController>(),
        ));
    gh.lazySingleton<_i805.CreateLiabilityUseCase>(
        () => _i805.CreateLiabilityUseCase(
              gh<_i813.LiabilityRepository>(),
              gh<_i1027.TransactionRepository>(),
              gh<_i572.WalletRepository>(),
              gh<_i105.GetWalletBookBalanceUseCase>(),
              gh<_i195.CurrencyConversionService>(),
            ));
    gh.lazySingleton<_i941.RecordLiabilityPaymentUseCase>(
        () => _i941.RecordLiabilityPaymentUseCase(
              gh<_i813.LiabilityRepository>(),
              gh<_i1027.TransactionRepository>(),
              gh<_i572.WalletRepository>(),
              gh<_i105.GetWalletBookBalanceUseCase>(),
              gh<_i195.CurrencyConversionService>(),
            ));
    gh.factory<_i571.AssistantAssetCatalog>(() => _i571.AssistantAssetCatalog(
          gh<_i136.UserLevelProvider>(),
          gh<_i663.GetLiabilityBalancesUseCase>(),
        ));
    gh.lazySingleton<_i109.CreateTransactionBatchUseCase>(
        () => _i109.CreateTransactionBatchUseCase(
              gh<_i28.CreateTransactionUseCase>(),
              gh<_i572.WalletRepository>(),
              gh<_i105.GetWalletBookBalanceUseCase>(),
            ));
    gh.lazySingleton<_i971.LiabilityListController>(
        () => _i971.LiabilityListController(
              gh<_i663.GetLiabilityBalancesUseCase>(),
              gh<_i610.DeleteLiabilityUseCase>(),
              gh<_i953.FinancialRefreshProvider>(),
            ));
    gh.lazySingleton<_i701.GetFinancialRunwayUseCase>(
        () => _i701.GetFinancialRunwayUseCase(
              gh<_i1027.TransactionRepository>(),
              gh<_i167.GetWalletBalancesUseCase>(),
              gh<_i1059.CategoryRepository>(),
              gh<_i544.BudgetLimitRepository>(),
            ));
    gh.factory<_i384.ReconciliationRecordActions>(
        () => _i384.ReconciliationRecordActions(
              gh<_i804.PerformReconciliationUseCase>(),
              gh<_i196.UndoReconciliationUseCase>(),
              gh<_i446.GetReconciliationHistoryUseCase>(),
              gh<_i29.GetReconciliationAvailabilityUseCase>(),
              gh<_i494.ReconciliationEffects>(),
            ));
    gh.factory<_i427.EmergencyFundAccess>(() => _i427.EmergencyFundAccess(
          gh<_i136.UserLevelProvider>(),
          gh<_i569.GetProfileSettingsUseCase>(),
          gh<_i220.UpdateProfileSettingsUseCase>(),
        ));
    gh.factory<_i400.ReportChartQueries>(() => _i400.ReportChartQueries(
          gh<_i951.GetTrendDataUseCase>(),
          gh<_i229.GetInvestmentTrendUseCase>(),
          gh<_i768.GetLiabilityTrendUseCase>(),
          gh<_i195.CurrencyConversionService>(),
        ));
    gh.factory<_i455.DeleteTransactionUseCase>(
        () => _i455.DeleteTransactionUseCase(
              gh<_i1027.TransactionRepository>(),
              gh<_i347.TransactionLegs>(),
            ));
    gh.lazySingleton<_i1003.BudgetLimitController>(
        () => _i1003.BudgetLimitController(
              gh<_i743.GetBudgetLimitStatsUseCase>(),
              gh<_i77.CreateBudgetLimitUseCase>(),
              gh<_i829.UpdateBudgetLimitUseCase>(),
              gh<_i256.UpdateBudgetLimitOrdersUseCase>(),
              gh<_i106.DeleteBudgetLimitUseCase>(),
              gh<_i195.CurrencyConversionService>(),
              gh<_i569.GetProfileSettingsUseCase>(),
              gh<_i423.CategoryChangeProvider>(),
            ));
    gh.factory<_i385.AssistantAssetLedger>(() => _i385.AssistantAssetLedger(
          gh<_i240.CreateInvestmentTransactionUseCase>(),
          gh<_i941.RecordLiabilityPaymentUseCase>(),
          gh<_i1027.TransactionRepository>(),
          gh<_i571.AssistantAssetCatalog>(),
          gh<_i195.CurrencyConversionService>(),
        ));
    gh.factory<_i799.AssistantSaveEffects>(() => _i799.AssistantSaveEffects(
          gh<_i953.FinancialRefreshProvider>(),
          gh<_i373.GuidelineProvider>(),
          gh<_i390.CheckBudgetThresholdUseCase>(),
        ));
    gh.lazySingleton<_i231.WalletController>(() => _i231.WalletController(
          gh<_i572.WalletRepository>(),
          gh<_i591.LoadWalletOverviewUseCase>(),
          gh<_i430.WalletLedger>(),
          gh<_i427.EmergencyFundAccess>(),
          gh<_i606.WalletChangeEffects>(),
        ));
    gh.factory<_i996.AssistantTransferLedger>(
        () => _i996.AssistantTransferLedger(
              gh<_i955.CreateWalletTransferUseCase>(),
              gh<_i1027.TransactionRepository>(),
              gh<_i195.CurrencyConversionService>(),
            ));
    gh.lazySingleton<_i920.ProfileController>(() => _i920.ProfileController(
          gh<_i470.ProfileSettingsActions>(),
          gh<_i189.ProfileAccountActions>(),
          gh<_i750.ProfileOnboardingActions>(),
          gh<_i237.ProfileAppActions>(),
          gh<_i811.UserLevelController>(),
        ));
    gh.factory<_i1005.QuickEntryParser>(() => _i1005.QuickEntryParser(
          gh<_i224.GetCategoriesUseCase>(),
          gh<_i121.ParseQuickEntryUseCase>(),
          gh<_i263.ParseSmartEntryUseCase>(),
          gh<_i306.AiFallbackPreferenceDataSource>(),
          gh<_i136.UserLevelProvider>(),
        ));
    gh.factory<_i215.AssistantLedger>(() => _i215.AssistantLedger(
          gh<_i1027.TransactionRepository>(),
          gh<_i28.CreateTransactionUseCase>(),
          gh<_i195.CurrencyConversionService>(),
          gh<_i385.AssistantAssetLedger>(),
          gh<_i996.AssistantTransferLedger>(),
        ));
    gh.lazySingleton<_i436.GenerateAiFinancialAdviceUseCase>(
        () => _i436.GenerateAiFinancialAdviceUseCase(
              gh<_i206.GetBudgetInsightsUseCase>(),
              gh<_i464.GetBudgetAnomaliesUseCase>(),
              gh<_i701.GetFinancialRunwayUseCase>(),
              gh<_i895.GetMonthlyCashFlowUseCase>(),
              gh<_i54.CcAiClient>(),
              gh<_i306.AiFallbackPreferenceDataSource>(),
            ));
    gh.lazySingleton<_i451.BudgetAllocationController>(
        () => _i451.BudgetAllocationController(
              gh<_i231.WalletController>(),
              gh<_i1003.BudgetLimitController>(),
              gh<_i663.GetLiabilityBalancesUseCase>(),
              gh<_i136.UserLevelProvider>(),
              gh<_i206.GetBudgetInsightsUseCase>(),
              gh<_i953.FinancialRefreshProvider>(),
            ));
    gh.factory<_i56.ReportAdviceAccess>(() => _i56.ReportAdviceAccess(
          gh<_i436.GenerateAiFinancialAdviceUseCase>(),
          gh<_i306.AiFallbackPreferenceDataSource>(),
          gh<_i866.AiAdviceCacheDataSource>(),
          gh<_i54.CcAnalytics>(),
        ));
    gh.factory<_i1007.AddLiabilitySheetController>(
        () => _i1007.AddLiabilitySheetController(
              gh<_i613.GetLiabilityCategoriesUseCase>(),
              gh<_i569.GetProfileSettingsUseCase>(),
              gh<_i805.CreateLiabilityUseCase>(),
              gh<_i231.WalletController>(),
              gh<_i663.GetLiabilityBalancesUseCase>(),
              gh<_i953.FinancialRefreshProvider>(),
              gh<_i373.GuidelineProvider>(),
              gh<_i463.UpdateLiabilityCategoryUseCase>(),
            ));
    gh.factory<_i985.QuickEntryBatchCommitter>(
        () => _i985.QuickEntryBatchCommitter(
              gh<_i109.CreateTransactionBatchUseCase>(),
              gh<_i390.CheckBudgetThresholdUseCase>(),
              gh<_i373.GuidelineProvider>(),
              gh<_i232.GuestLoginPromptService>(),
            ));
    gh.factory<_i752.AddBudgetLimitSheetController>(
        () => _i752.AddBudgetLimitSheetController(
              gh<_i1041.GetCategoriesUseCase>(),
              gh<_i393.GetCategoryAverageMonthlySpendUseCase>(),
              gh<_i1003.BudgetLimitController>(),
              gh<_i373.GuidelineProvider>(),
              gh<_i998.BudgetLimitEditPolicy>(),
            ));
    gh.factory<_i1051.ReconciliationController>(
        () => _i1051.ReconciliationController(
              gh<_i167.GetWalletBalancesUseCase>(),
              gh<_i384.ReconciliationRecordActions>(),
              gh<_i136.UserLevelProvider>(),
            ));
    gh.factory<_i418.ReportOverviewQueries>(() => _i418.ReportOverviewQueries(
          gh<_i169.GetCategorySpendingUseCase>(),
          gh<_i701.GetFinancialRunwayUseCase>(),
          gh<_i572.WalletRepository>(),
        ));
    gh.factory<_i1040.QuickEntryHandler>(() => _i1040.QuickEntryHandler(
          gh<_i1005.QuickEntryParser>(),
          gh<_i54.CcSpeechRecognizer>(),
          gh<_i985.QuickEntryBatchCommitter>(),
          gh<_i305.QuickEntryAnalytics>(),
          gh<_i789.NavigationBarVisibilityProvider>(),
        ));
    gh.factory<_i433.LoadAssistantCatalogUseCase>(
        () => _i433.LoadAssistantCatalogUseCase(
              gh<_i572.WalletRepository>(),
              gh<_i1059.CategoryRepository>(),
              gh<_i105.GetWalletBookBalanceUseCase>(),
              gh<_i195.CurrencyConversionService>(),
              gh<_i571.AssistantAssetCatalog>(),
            ));
    gh.factory<_i797.AddInvestmentSheetController>(
        () => _i797.AddInvestmentSheetController(
              gh<_i231.WalletController>(),
              gh<_i224.GetCategoriesUseCase>(),
              gh<_i569.GetProfileSettingsUseCase>(),
              gh<_i953.FinancialRefreshProvider>(),
              gh<_i373.GuidelineProvider>(),
            ));
    gh.factory<_i353.ReportController>(() => _i353.ReportController(
          gh<_i418.ReportOverviewQueries>(),
          gh<_i400.ReportChartQueries>(),
          gh<_i56.ReportAdviceAccess>(),
          gh<_i136.UserLevelProvider>(),
          gh<_i179.ReconciledPeriodLock>(),
        ));
    gh.factory<_i95.AddLiquidSheetController>(
        () => _i95.AddLiquidSheetController(
              gh<_i231.WalletController>(),
              gh<_i224.GetCategoriesUseCase>(),
              gh<_i569.GetProfileSettingsUseCase>(),
              gh<_i427.EmergencyFundAccess>(),
              gh<_i606.WalletChangeEffects>(),
            ));
    gh.lazySingleton<_i630.BorrowFormController>(
        () => _i630.BorrowFormController(gh<_i1040.QuickEntryHandler>()));
    gh.lazySingleton<_i198.LendFormController>(
        () => _i198.LendFormController(gh<_i1040.QuickEntryHandler>()));
    gh.factory<_i754.ExpenseFormController>(() => _i754.ExpenseFormController(
          gh<_i1027.TransactionRepository>(),
          gh<_i1041.GetCategoriesUseCase>(),
          gh<_i373.GuidelineProvider>(),
          gh<_i1040.QuickEntryHandler>(),
          gh<_i1032.OnlineLocationAccess>(),
        ));
    gh.factory<_i594.IncomeFormController>(() => _i594.IncomeFormController(
          gh<_i1027.TransactionRepository>(),
          gh<_i1041.GetCategoriesUseCase>(),
          gh<_i1040.QuickEntryHandler>(),
        ));
    gh.factory<_i135.InvestmentFormController>(
        () => _i135.InvestmentFormController(
              gh<_i1041.GetCategoriesUseCase>(),
              gh<_i569.GetProfileSettingsUseCase>(),
              gh<_i240.CreateInvestmentTransactionUseCase>(),
              gh<_i373.GuidelineProvider>(),
              gh<_i1040.QuickEntryHandler>(),
            ));
  }
}

class _$FinancialFunctionsModule extends _i369.FinancialFunctionsModule {}
