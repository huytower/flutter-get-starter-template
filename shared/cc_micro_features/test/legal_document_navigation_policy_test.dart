import 'package:cc_micro_features/features/web/presentation/pages/legal_document_navigation_policy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const terms = 'assets/legal/terms_of_service.html';
  const privacy = 'assets/legal/privacy_policy.html';
  for (final root in [
    'file:///android_asset/flutter_assets/',
    'file:///private/var/containers/Bundle/Application/example/Runner.app/Frameworks/App.framework/flutter_assets/',
  ]) {
    test('keeps bundled sibling and fragment links under $root', () {
      final policy = LegalDocumentNavigationPolicy(
        assetPath: terms,
        allowedAssetPaths: [privacy],
      );
      expect(policy.allowsNavigation('$root$terms'), isTrue);
      expect(policy.allowsNavigation('$root$privacy'), isFalse);
      policy.bindInitialUrl('$root$terms');
      expect(policy.allowsNavigation('$root$terms#english'), isTrue);
      expect(policy.allowsNavigation('$root$privacy'), isTrue);
      expect(
        policy.allowsNavigation('${root}assets/legal/other.html'),
        isFalse,
      );
      expect(policy.allowsNavigation('file:///untrusted/$privacy'), isFalse);
      policy.bindInitialUrl('file:///untrusted/$terms');
      expect(policy.allowsNavigation('file:///untrusted/$privacy'), isFalse);
    });
  }
  test('blocks network, custom schemes, queries and encoded path escapes', () {
    final policy = LegalDocumentNavigationPolicy(assetPath: terms);
    policy.bindInitialUrl('file:///android_asset/flutter_assets/$terms');
    for (final url in [
      'https://example.com/$terms',
      'http://example.com/$terms',
      'javascript:alert(1)',
      'intent://example',
      'data:text/html,example',
      'file://example.com/$terms',
      'file:///android_asset/flutter_assets/$terms?script=example',
      'file:///android_asset/flutter_assets/assets%2flegal/terms_of_service.html',
      'file:///android_asset/flutter_assets/assets%5clegal/terms_of_service.html',
      'file:///android_asset/flutter_assets/assets/legal/../private.html',
    ]) {
      expect(policy.allowsNavigation(url), isFalse, reason: url);
    }
  });
  test('rejects invalid caller asset paths', () {
    for (final asset in [
      '',
      '../private.html',
      '/private.html',
      'https://example.com',
    ]) {
      final policy = LegalDocumentNavigationPolicy(assetPath: asset);
      expect(policy.allowsNavigation('file:///assets/$asset'), isFalse);
    }
  });
}
