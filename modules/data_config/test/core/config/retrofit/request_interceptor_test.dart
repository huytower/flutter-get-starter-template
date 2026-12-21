import 'package:data_config/core/config/retrofit/interceptors/request_interceptor.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';

class _OnlineConnection implements InternetConnection {
  @override
  Future<bool> get hasInternetAccess async => true;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _CapturingHandler extends RequestInterceptorHandler {
  RequestOptions? passed;
  DioException? rejected;

  @override
  void next(RequestOptions requestOptions) {
    passed = requestOptions;
  }

  @override
  void reject(
    DioException error, [
    bool callFollowingErrorInterceptor = false,
  ]) {
    rejected = error;
  }
}

void main() {
  group('RequestInterceptor transport policy', () {
    test('release mode (enforceHttps443=true) allows https on port 443', () async {
      final interceptor = RequestInterceptor(
        _OnlineConnection(),
        enforceHttps443: true,
      );
      final handler = _CapturingHandler();

      await interceptor.onRequest(
        RequestOptions(path: 'https://api.example.com/rates'),
        handler,
      );

      expect(handler.rejected, isNull);
      expect(handler.passed, isNotNull);
    });

    test('release mode (enforceHttps443=true) rejects http on port 80', () async {
      final interceptor = RequestInterceptor(
        _OnlineConnection(),
        enforceHttps443: true,
      );
      final handler = _CapturingHandler();

      await interceptor.onRequest(
        RequestOptions(path: 'http://api.example.com/rates'),
        handler,
      );

      expect(handler.passed, isNull);
      expect(handler.rejected?.error, 'HTTPS on port 443 required');
    });

    test('release mode (enforceHttps443=true) rejects https on non-443 port', () async {
      final interceptor = RequestInterceptor(
        _OnlineConnection(),
        enforceHttps443: true,
      );
      final handler = _CapturingHandler();

      await interceptor.onRequest(
        RequestOptions(path: 'https://api.example.com:8443/rates'),
        handler,
      );

      expect(handler.passed, isNull);
      expect(handler.rejected?.error, 'HTTPS on port 443 required');
    });

    test('debug mode (enforceHttps443=false) allows http:80 and custom ports', () async {
      final interceptor = RequestInterceptor(
        _OnlineConnection(),
        enforceHttps443: false,
      );

      final httpHandler = _CapturingHandler();
      await interceptor.onRequest(
        RequestOptions(path: 'http://localhost:8080/rates'),
        httpHandler,
      );
      expect(httpHandler.rejected, isNull);
      expect(httpHandler.passed, isNotNull);

      final httpsHandler = _CapturingHandler();
      await interceptor.onRequest(
        RequestOptions(path: 'https://api.example.com:8443/rates'),
        httpsHandler,
      );
      expect(httpsHandler.rejected, isNull);
      expect(httpsHandler.passed, isNotNull);
    });
  });
}
