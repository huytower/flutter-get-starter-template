import 'package:cc_sdk/export_cc_sdk.dart';
import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'legal_document_navigation_policy.dart';

/// Full-screen page showing a bundled HTML legal document (Terms of Service,
/// Privacy Policy, ...) under a gradient app bar.
///
/// A document may hold several languages and switch between them with a
/// JavaScript function. Once the page has loaded, the script mapped to the
/// app's language code in [languageScripts] runs, or [defaultScript] when the
/// language has none. Leave both empty for a single-language document.
///
/// ```dart
/// LegalDocumentPage(
///   assetPath: 'assets/legal/privacy_policy.html',
///   title: tr('privacy_policy'),
///   languageScripts: const {'vi': 'showVietnamese()'},
///   defaultScript: 'showEnglish()',
/// )
/// ```
class LegalDocumentPage extends StatefulWidget {
  const LegalDocumentPage({
    super.key,
    required this.assetPath,
    required this.title,
    this.languageScripts = const {},
    this.defaultScript,
    this.allowedAssetPaths = const [],
  });

  /// Flutter asset path of the HTML file.
  final String assetPath;

  /// Already-translated app bar title.
  final String title;

  /// Language code -> JavaScript to run after loading.
  final Map<String, String> languageScripts;

  /// JavaScript to run when [languageScripts] has no entry for the language.
  final String? defaultScript;

  /// Bundled documents linked from this page, relative to the Flutter asset root.
  final List<String> allowedAssetPaths;

  @override
  State<LegalDocumentPage> createState() => _LegalDocumentPageState();
}

class _LegalDocumentPageState extends State<LegalDocumentPage> {
  late final WebViewController _controller;
  late final LegalDocumentNavigationPolicy _navigation;
  bool _hasLoading = true;

  @override
  void initState() {
    super.initState();
    _navigation = LegalDocumentNavigationPolicy(
      assetPath: widget.assetPath,
      allowedAssetPaths: widget.allowedAssetPaths,
    );
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.transparent)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (request) =>
              _navigation.allowsNavigation(request.url)
              ? NavigationDecision.navigate
              : NavigationDecision.prevent,
          onPageStarted: (url) {
            _navigation.bindInitialUrl(url);
            if (mounted) setState(() => _hasLoading = true);
          },
          onPageFinished: _onPageFinished,
        ),
      )
      ..loadFlutterAsset(widget.assetPath);
  }

  void _onPageFinished(String url) {
    if (!mounted || !_navigation.allowsNavigation(url)) return;
    setState(() => _hasLoading = false);
    final languageCode = Localizations.localeOf(context).languageCode;
    final script = widget.languageScripts[languageCode] ?? widget.defaultScript;
    'Loaded ${widget.assetPath} for language $languageCode'.Log(
      'LegalDocumentPage',
    );
    if (script != null) _controller.runJavaScript(script);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.ccColorScheme;
    return Scaffold(
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? Theme.of(context).scaffoldBackgroundColor
          : scheme.surface,
      appBar: CcGradientAppBar.create(
        context,
        leading: CcIconButton.bouncing(
          icon: CcPackIcon(
            Icons.arrow_back_ios_new_rounded,
            color: scheme.onPrimary,
            size: context.respIconSize(baseSize: 24),
          ),
          onTap: () => Navigator.of(context).pop(),
        ),
        title: Center(
          child: CcText(
            widget.title,
            textStyle: context.ccTextTheme.titleMedium?.copyWith(
              fontWeight: CcTypographyParams.bold,
              color: scheme.onPrimary,
            ),
          ),
        ),
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_hasLoading) const Center(child: CircularProgressIndicator()),
        ],
      ),
    );
  }
}
