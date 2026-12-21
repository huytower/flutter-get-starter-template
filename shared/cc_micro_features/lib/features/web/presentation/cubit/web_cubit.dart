import 'dart:ui';

import 'package:bloc/bloc.dart';
import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:injectable/injectable.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'web_state.dart';

@injectable
class WebCubit extends Cubit<WebState> {
  WebCubit() : super(WebState.init());

  /// [url] overrides the page currently loaded; an empty/invalid URL fails
  /// closed with [CcLayoutStatus.error].
  Future<void> initController({
    String? url,
    bool enableJavaScript = false,
    Set<String> allowedHosts = const {},
    Set<String> allowedPaths = const {},
  }) async {
    final targetUrl = url ?? state.url;
    final origin = Uri.tryParse(targetUrl);
    if (origin == null ||
        !allowsNavigation(
          origin,
          targetUrl,
          allowedHosts: allowedHosts,
          allowedPaths: allowedPaths,
        )) {
      emit(state.copyWith(status: CcLayoutStatus.error));
      return;
    }
    try {
      final controller = WebViewController();
      await controller.setJavaScriptMode(
        enableJavaScript
            ? JavaScriptMode.unrestricted
            : JavaScriptMode.disabled,
      );
      await controller.setBackgroundColor(const Color(0x00000000));
      await controller.setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (request) => allowsNavigation(
            origin,
            request.url,
            allowedHosts: allowedHosts,
            allowedPaths: allowedPaths,
          )
              ? NavigationDecision.navigate
              : NavigationDecision.prevent,
          onPageStarted: (_) => _setStatus(CcLayoutStatus.loading),
          onPageFinished: (_) => _setStatus(CcLayoutStatus.success),
          onWebResourceError: (error) {
            if (error.isForMainFrame != false) _setStatus(CcLayoutStatus.error);
          },
        ),
      );
      if (isClosed) return;
      emit(state.copyWith(controller: controller, url: targetUrl));
      await controller.loadRequest(origin);
    } catch (_) {
      _setStatus(CcLayoutStatus.error);
    }
  }

  void _setStatus(CcLayoutStatus status) {
    if (!isClosed) emit(state.copyWith(status: status));
  }

  static bool allowsNavigation(
    Uri origin,
    String target, {
    Set<String> allowedHosts = const {},
    Set<String> allowedPaths = const {},
  }) {
    final uri = Uri.tryParse(target);
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.port != 443 ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        origin.scheme != uri.scheme ||
        origin.host != uri.host ||
        origin.port != uri.port) {
      return false;
    }
    if (allowedHosts.isNotEmpty && !allowedHosts.contains(uri.host)) {
      return false;
    }
    if (allowedPaths.isNotEmpty && !allowedPaths.contains(uri.path)) {
      return false;
    }
    return true;
  }
}
