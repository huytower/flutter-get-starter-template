import 'package:cc_sdk/export_cc_sdk.dart';
import 'package:domain_features/core/location/online_location_access.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';

class _Connection extends Fake implements InternetConnection {
  bool hasOnline = false;
  @override
  Future<bool> get hasInternetAccess async => hasOnline;
}

class _Location extends Fake implements CcLocationService {
  int calls = 0;
  @override
  Future<CcGeoPosition?> getCurrentPosition() async {
    calls++;
    return null;
  }

  @override
  Future<CcGeoPosition?> getLastKnownPosition() async {
    calls++;
    return null;
  }
}

void main() {
  test(
    'offline calls do not reach the permission or location service',
    () async {
      final connection = _Connection();
      final location = _Location();
      final access = OnlineLocationAccess(location, connection);
      await access.currentPosition();
      await access.lastKnownPosition();
      expect(location.calls, 0);
      connection.hasOnline = true;
      await access.currentPosition();
      expect(location.calls, 1);
    },
  );
}
