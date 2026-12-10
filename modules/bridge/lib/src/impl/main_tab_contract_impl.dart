import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';

import '../contracts/main_tab.dart';
import '../contracts/main_tab_contract.dart';

@LazySingleton(as: MainTabContract)
class MainTabContractImpl implements MainTabContract {
  final ValueNotifier<MainTab?> _requested = ValueNotifier<MainTab?>(null);

  @override
  ValueListenable<MainTab?> get requestedTab => _requested;

  @override
  void request(MainTab tab) => _requested.value = tab;

  @override
  void markShown() => _requested.value = null;
}
