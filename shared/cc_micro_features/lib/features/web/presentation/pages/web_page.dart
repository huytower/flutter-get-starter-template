import 'package:auto_route/annotations.dart';
import 'package:cc_micro_features/l10n/cc_mf_locale_keys.dart';
import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../../core/di/di.dart';
import '../cubit/web_cubit.dart';

@RoutePage()
class WebPage extends StatelessWidget {
  const WebPage({
    super.key,
    this.url,
    this.title,
    this.enableJavaScript = false,
    this.allowedHosts = const {},
    this.allowedPaths = const {},
  });

  final String? url;
  final String? title;
  final bool enableJavaScript;
  final Set<String> allowedHosts;
  final Set<String> allowedPaths;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => getIt<WebCubit>()
        ..initController(
          url: url,
          enableJavaScript: enableJavaScript,
          allowedHosts: allowedHosts,
          allowedPaths: allowedPaths,
        ),
      child: _WebViewPage(title: title),
    );
  }
}

class _WebViewPage extends StatefulWidget {
  const _WebViewPage({this.title});

  final String? title;

  @override
  State<_WebViewPage> createState() => _WebViewPageState();
}

class _WebViewPageState extends State<_WebViewPage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? Theme.of(context).scaffoldBackgroundColor
          : context.ccColorScheme.surface,
      appBar: AppBar(
        title: CcText(
          widget.title ?? el.tr(CcMfLocaleKeys.auth_terms),
          textStyle: context.ccTextTheme.titleMedium,
        ),
        centerTitle: true,
        backgroundColor: context.ccColorScheme.surface,
        elevation: 0,
        leading: CcBackButton(onTap: () => Navigator.of(context).pop()),
      ),
      body: Stack(
        children: [_buildWebView(context), _buildLoadingIndicator(context)],
      ),
    );
  }

  Widget _buildWebView(BuildContext context) {
    final state = context.watch<WebCubit>().state;

    if (state.status == CcLayoutStatus.error) {
      return Center(
        child: CcText(
          el.tr(CcMfLocaleKeys.web_load_failed),
          textStyle: context.ccTextTheme.bodyMedium,
        ),
      );
    }

    final controller = state.controller;
    if (controller == null) return const SizedBox.shrink();

    return WebViewWidget(controller: controller);
  }

  Widget _buildLoadingIndicator(BuildContext context) {
    final status = context.watch<WebCubit>().state.status;
    if (status == CcLayoutStatus.loading) {
      return const Center(child: CircularProgressIndicator());
    }
    return const SizedBox.shrink();
  }
}
