import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Pilihan tampilan (ikut sistem / terang / gelap), disimpan di HP.
class ThemeModeController extends ValueNotifier<ThemeMode> {
  ThemeModeController() : super(ThemeMode.system);

  static final instance = ThemeModeController();
  static const _key = 'app.theme_mode';

  /// Dipanggil sekali sebelum runApp supaya app tidak berkedip ganti tema.
  Future<void> load() async {
    try {
      final saved = (await SharedPreferences.getInstance()).getString(_key);
      value = ThemeMode.values.asNameMap()[saved] ?? ThemeMode.system;
    } catch (e) {
      // Gagal baca pilihan tidak boleh menghalangi app terbuka.
      debugPrint('Gagal membaca pilihan tema: $e');
    }
  }

  Future<void> select(ThemeMode mode) async {
    value = mode;
    try {
      await (await SharedPreferences.getInstance()).setString(_key, mode.name);
    } catch (e) {
      debugPrint('Gagal menyimpan pilihan tema: $e');
    }
  }
}

extension ThemeModeLabel on ThemeMode {
  String get label => switch (this) {
    ThemeMode.system => 'Ikuti sistem',
    ThemeMode.light => 'Terang',
    ThemeMode.dark => 'Gelap',
  };
}
