import 'package:cc_micro_features/core/di/di.dart';
import 'package:cc_micro_features/features/auth/data/datasources/auth_preference_datasource.dart';
import 'package:cc_micro_features/features/auth/domain/repositories/auth_repository.dart';
import 'package:cc_micro_features/features/auth/domain/usecases/link_with_apple_usecase.dart';
import 'package:cc_micro_features/features/auth/domain/usecases/link_with_google_usecase.dart';
import 'package:cc_micro_features/features/auth/domain/usecases/login_usecase.dart';
import 'package:cc_micro_features/features/auth/domain/usecases/login_with_apple_usecase.dart';
import 'package:cc_micro_features/features/auth/domain/usecases/login_with_google_usecase.dart';
import 'package:cc_micro_features/features/auth/presentation/bloc/login_bloc.dart';
import 'package:cc_micro_features/features/auth/presentation/pages/login_page.dart';
import 'package:cc_micro_features/l10n/cc_mf_translations.dart';
import 'package:cc_sdk/export_cc_sdk.dart' show CcAnalytics;
import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/src/localization.dart';
import 'package:easy_localization/src/translations.dart';
import 'package:firebase_auth_platform_interface/firebase_auth_platform_interface.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:theme/export_theme.dart';

class _AuthPlatform extends FirebaseAuthPlatform {
  @override
  FirebaseAuthPlatform delegateFor({required FirebaseApp app}) => this;

  @override
  FirebaseAuthPlatform setInitialValues({
    InternalUserDetails? currentUser,
    String? languageCode,
  }) => this;

  @override
  UserPlatform? get currentUser => null;
}

class _Repository implements AuthRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Analytics implements CcAnalytics {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final font = FontLoader('packages/theme/PlusJakartaSans')
      ..addFont(
        rootBundle.load(
          'packages/theme/assets/fonts/PlusJakartaSans-Variable.ttf',
        ),
      );
    await font.load();
    setupFirebaseCoreMocks();
    await Firebase.initializeApp();
    FirebaseAuthPlatform.instance = _AuthPlatform();
    Localization.load(
      const Locale('vi'),
      translations: Translations(CcMfTranslations.mapLocales['vi']!),
    );
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    final repository = _Repository();
    final preferences = AuthPreferenceDataSource();
    // LoginPage is the existing composition root for these dependencies.
    getIt.registerSingleton<AuthPreferenceDataSource>(preferences);
    getIt.registerFactory<LoginBloc>(
      () => LoginBloc(
        LoginUseCase(repository),
        LoginWithGoogleUseCase(repository),
        LinkWithGoogleUseCase(repository),
        LoginWithAppleUseCase(repository),
        LinkWithAppleUseCase(repository),
        preferences,
        _Analytics(),
      ),
    );
  });

  tearDown(() => getIt.reset());

  for (final window in CcReferenceWindows.all) {
    testWidgets('login paints through bottom inset on ${window.name}', (
      tester,
    ) async {
      tester.view.physicalSize = window.size;
      tester.view.devicePixelRatio = 1;
      final insets = FakeViewPadding(
        left: window.padding.left,
        top: window.padding.top,
        right: window.padding.right,
        bottom: 34,
      );
      tester.view.padding = insets;
      tester.view.viewPadding = insets;
      addTearDown(tester.view.reset);
      final navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navigator,
          theme: createLightTheme(AppStyle.pop),
          home: const Scaffold(body: Text('Previous page')),
        ),
      );
      navigator.currentState!.push(
        MaterialPageRoute<void>(builder: (_) => const LoginPage()),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.takeException(), isNull);
      await tester.pumpAndSettle();

      final layout = find.byType(CcGradientCardLayout);
      expect(tester.getRect(layout).bottom, window.size.height);
      final scaffold = tester.widget<Scaffold>(
        find.descendant(
          of: find.byType(LoginPage),
          matching: find.byType(Scaffold),
        ),
      );
      expect(scaffold.backgroundColor!.a, 1);
      final scroll = tester.widget<SingleChildScrollView>(
        find
            .descendant(
              of: layout,
              matching: find.byType(SingleChildScrollView),
            )
            .first,
      );
      expect(
        scroll.padding!.resolve(TextDirection.ltr).bottom,
        greaterThan(34),
      );
      expect(tester.takeException(), isNull);

      navigator.currentState!.pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.takeException(), isNull);
      await tester.pumpAndSettle();
    });
  }
}
