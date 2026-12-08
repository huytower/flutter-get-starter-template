import 'dart:io';

import 'package:domain_features/core/presentation/widgets/category/category_pop_icons.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:theme/export_theme.dart';

void main() {
  test('every default category has a Pop icon file', () {
    final seedFile = File(
      'lib/features/category/data/datasources/local/category_seed.dart',
    ).readAsStringSync();
    // The name keys of the categories themselves (groups are not shown as
    // cards).
    final keys = RegExp(r'PrjLocaleKeys\.category_(\w+)')
        .allMatches(seedFile)
        .map((m) => m.group(1)!)
        .where((name) => !name.contains('group'))
        .map((name) => 'category.$name')
        .toSet();
    expect(keys, isNotEmpty);

    for (final key in keys) {
      final icon = CategoryPopIcons.of(key);
      expect(icon, isNotNull, reason: key);
      expect(
        File('../theme/${PrjPopIcons.assetOf(icon!)}').existsSync(),
        isTrue,
        reason: icon,
      );
    }
  });
}
