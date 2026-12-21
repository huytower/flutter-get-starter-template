import 'package:cc_sdk/export_cc_sdk.dart';
import 'package:injectable/injectable.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';

/// Defers location permissions and network geocoding until internet is available.
@injectable
class OnlineLocationAccess {
  @factoryMethod
  OnlineLocationAccess(this._location, InternetConnection connection)
    : _hasInternet = (() => connection.hasInternetAccess);

  OnlineLocationAccess.offline()
    : _location = CcNoopLocationService(),
      _hasInternet = (() async => false);

  final CcLocationService _location;
  final Future<bool> Function() _hasInternet;

  Future<CcGeoPosition?> currentPosition() async {
    try {
      if (!await _hasInternet()) return null;
      return await _location.getCurrentPosition();
    } catch (_) {
      return null;
    }
  }

  Future<CcGeoPosition?> lastKnownPosition() async {
    try {
      if (!await _hasInternet()) return null;
      return await _location.getLastKnownPosition();
    } catch (_) {
      return null;
    }
  }
}
