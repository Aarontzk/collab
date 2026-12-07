import 'package:flutter/material.dart';

/// Akses singkat ke tema aktif, supaya screen mengambil warna dan huruf
/// dari colorScheme dan textTheme (ikut terang/gelap), bukan konstanta.
extension ThemeContext on BuildContext {
  ColorScheme get colors => Theme.of(this).colorScheme;
  TextTheme get textTheme => Theme.of(this).textTheme;

  /// Gaya teks app yang dulu ada di CText, sekarang diturunkan dari textTheme.
  AppText get text => AppText(Theme.of(this));
}

/// Pemetaan gaya CText lama ke peran textTheme M3.
/// Nama dibiarkan sama dengan CText agar mudah dipindah.
class AppText {
  AppText(ThemeData theme)
    : _t = theme.textTheme,
      _c = theme.colorScheme;

  final TextTheme _t;
  final ColorScheme _c;

  static const _tabular = [FontFeature.tabularFigures()];

  TextStyle _of(TextStyle? s, FontWeight w, [Color? color]) =>
      (s ?? const TextStyle()).copyWith(
        fontWeight: w,
        color: color ?? _c.onSurface,
      );

  /// Judul section ("Tenggat terdekat", "Kelompokmu").
  TextStyle get section => _of(_t.titleMedium, FontWeight.w700);

  /// Judul section tebal ("Tugas kelompok").
  TextStyle get sectionStrong => _of(_t.titleMedium, FontWeight.w800);

  /// Judul kartu kelompok / item carousel.
  TextStyle get cardTitle => _of(_t.titleSmall, FontWeight.w700);

  /// Judul baris tugas.
  TextStyle get rowTitle => _of(_t.titleSmall, FontWeight.w600);

  /// Judul halaman detail.
  TextStyle get title => _of(_t.titleLarge, FontWeight.w700);

  TextStyle get body => _of(_t.bodyLarge, FontWeight.w500);
  TextStyle get meta =>
      _of(_t.bodyMedium, FontWeight.w500, _c.onSurfaceVariant);
  TextStyle get label =>
      _of(_t.labelMedium, FontWeight.w600, _c.onSurfaceVariant);
  TextStyle get labelInk => _of(_t.labelMedium, FontWeight.w600);
  TextStyle get caption =>
      _of(_t.labelMedium, FontWeight.w600, _c.onSurfaceVariant);
  TextStyle get chip => _of(_t.labelMedium, FontWeight.w700);

  /// Angka ringkasan (jumlah, skor).
  TextStyle get stat =>
      _of(_t.titleLarge, FontWeight.w800).copyWith(fontFeatures: _tabular);

  /// Angka besar di kartu utama.
  TextStyle get bigNumber => _of(
    _t.headlineLarge,
    FontWeight.w800,
    _c.primary,
  ).copyWith(fontFeatures: _tabular);

  /// Persentase kecil (progres).
  TextStyle get percent => _of(
    _t.labelMedium,
    FontWeight.w800,
    _c.primary,
  ).copyWith(fontFeatures: _tabular);
}
