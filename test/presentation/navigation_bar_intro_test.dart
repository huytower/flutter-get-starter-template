import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_flutter_template/presentation/main_navigation/logic/navigation_bar_intro.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('the first launch is reported once, later ones are not', () async {
    const intro = NavigationBarIntro();

    expect(await intro.takeFirstLaunch(), isTrue);
    expect(await intro.takeFirstLaunch(), isFalse);
    expect(await const NavigationBarIntro().takeFirstLaunch(), isFalse);
  });
}
