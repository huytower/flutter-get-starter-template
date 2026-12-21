import 'package:cc_micro_features/features/web/presentation/cubit/web_cubit.dart';
import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final origin = Uri.parse('https://app-qltc.vercel.app/terms-of-service');
  const allowedHosts = {'app-qltc.vercel.app'};
  const allowedPaths = {
    '/login',
    '/terms-of-service',
    '/privacy-policy',
    '/delete-account',
  };

  test('document navigation requires the original HTTPS:443 origin', () {
    expect(
      WebCubit.allowsNavigation(
        origin,
        'https://app-qltc.vercel.app/privacy-policy',
      ),
      isTrue,
    );
    for (final target in [
      'http://app-qltc.vercel.app/terms-of-service',
      'https://app-qltc.vercel.app:8443/terms-of-service',
      'https://app-qltc.vercel.app.other.invalid/terms-of-service',
      'https://user@app-qltc.vercel.app/terms-of-service',
      'file:///private/document',
      'data:text/html,hello',
      'about:blank',
    ]) {
      expect(
        WebCubit.allowsNavigation(origin, target),
        isFalse,
        reason: target,
      );
    }
  });

  test('allowlist restricts navigation to approved hosts and paths', () {
    for (final path in allowedPaths) {
      expect(
        WebCubit.allowsNavigation(
          origin,
          'https://app-qltc.vercel.app$path',
          allowedHosts: allowedHosts,
          allowedPaths: allowedPaths,
        ),
        isTrue,
        reason: path,
      );
    }

    for (final blocked in [
      'https://app-qltc.vercel.app/admin',
      'https://app-qltc.vercel.app/external',
      'https://evil.example.com/login',
    ]) {
      expect(
        WebCubit.allowsNavigation(
          origin,
          blocked,
          allowedHosts: allowedHosts,
          allowedPaths: allowedPaths,
        ),
        isFalse,
        reason: blocked,
      );
    }
  });

  test('invalid or empty initial URL fails before opening a platform view', () async {
    for (final invalid in [null, '', 'file:///private/document']) {
      final cubit = WebCubit();
      await cubit.initController(url: invalid);
      expect(cubit.state.status, CcLayoutStatus.error, reason: '$invalid');
      expect(cubit.state.controller, isNull, reason: '$invalid');
      await cubit.close();
    }
  });
}
