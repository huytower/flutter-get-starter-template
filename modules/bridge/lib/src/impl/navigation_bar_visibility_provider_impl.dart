import 'package:domain_features/core/contracts/navigation_bar_visibility_provider.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';

@LazySingleton(as: NavigationBarVisibilityProvider)
class NavigationBarVisibilityProviderImpl
    implements NavigationBarVisibilityProvider {
  final Set<Object> _holders = {};
  final ValueNotifier<bool> _hasHeldHidden = ValueNotifier<bool>(false);

  @override
  ValueListenable<bool> get hasHeldHidden => _hasHeldHidden;

  @override
  void holdHidden(Object holder) {
    _holders.add(holder);
    _hasHeldHidden.value = true;
  }

  @override
  void release(Object holder) {
    _holders.remove(holder);
    _hasHeldHidden.value = _holders.isNotEmpty;
  }
}
