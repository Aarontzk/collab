import 'package:collab/utils/theme.dart';
import 'package:collab/utils/theme_mode_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('default ikut sistem kalau belum pernah memilih', () async {
    SharedPreferences.setMockInitialValues({});
    final c = ThemeModeController();
    await c.load();
    expect(c.value, ThemeMode.system);
  });

  test('pilihan tersimpan dan terbaca lagi', () async {
    SharedPreferences.setMockInitialValues({});
    await ThemeModeController().select(ThemeMode.dark);
    final reopened = ThemeModeController();
    await reopened.load();
    expect(reopened.value, ThemeMode.dark);
  });

  test('nilai tersimpan yang tidak dikenal kembali ke sistem', () async {
    SharedPreferences.setMockInitialValues({'app.theme_mode': 'ungu'});
    final c = ThemeModeController();
    await c.load();
    expect(c.value, ThemeMode.system);
  });

  test('tema gelap memakai skema gelap, tema terang tetap putih', () {
    expect(collabDarkTheme.colorScheme.brightness, Brightness.dark);
    expect(collabDarkTheme.scaffoldBackgroundColor, isNot(Colors.white));
    expect(collabTheme.scaffoldBackgroundColor, Colors.white);
    expect(collabTheme.cardTheme.color, Colors.white);
  });
}
