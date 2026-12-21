import 'package:app_config/core/config/app/prj_env.dart';
import 'package:cc_sdk/export_cc_sdk.dart';
import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';
import 'package:message/export_message.dart';

/// Enforces transport policy (HTTPS:443 in release when [enforceHttps443] is
/// true), rejects requests while offline, and drops headers marked "empty".
class RequestInterceptor extends Interceptor {
  RequestInterceptor(
    this._connection, {
    this.enforceHttps443 = PrjEnv.enforceHttps443,
  });

  final InternetConnection _connection;
  final bool enforceHttps443;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final uri = options.uri;
    if (uri.host.isEmpty || uri.userInfo.isNotEmpty) {
      return handler.reject(
        DioException(requestOptions: options, error: 'Invalid request URI'),
      );
    }
    if (enforceHttps443 && (uri.scheme != 'https' || uri.port != 443)) {
      return handler.reject(
        DioException(
          requestOptions: options,
          error: 'HTTPS on port 443 required',
        ),
      );
    }

    /// Check internet connection
    final hasInternet = await CcNetworkHelper(_connection).hasInternet;
    if (!hasInternet) {
      final errorMsg = el.tr(PrjLocaleKeys.app_error_network);
      errorMsg.Log();
      return handler.reject(
        DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
          error: errorMsg,
        ),
      );
    }

    /// Handle token logic or specific header cleanup
    ccWhen(
      conditions: {
        options.headers.containsValue("empty"): () {
          options.headers.removeWhere((key, value) => value == "empty");
        },
      },
    );

    return handler.next(options);
  }
}
