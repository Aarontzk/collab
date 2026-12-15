import 'package:flutter/material.dart';

/// Peran warna app yang tidak punya padanan langsung di M3.
/// Semuanya ikut terang/gelap dari [ColorScheme.brightness].
extension AppRoles on ColorScheme {
  bool get _dark => brightness == Brightness.dark;

  /// Latar kartu, sheet, dialog, dan isian: putih di mode terang, satu
  /// tingkat di atas latar halaman di mode gelap.
  Color get card => _dark ? surfaceContainer : surfaceContainerLowest;

  /// Latar halaman yang isinya kartu tanpa garis: abu muda di mode terang,
  /// lebih gelap dari kartu di mode gelap.
  Color get canvas => _dark ? surface : surfaceContainerLow;

  /// Kotak di dalam kartu (catatan, lampiran, isian).
  Color get inset => _dark ? surfaceContainerHigh : surfaceContainerLow;

  /// Latar pil netral di atas kartu.
  Color get chip => _dark ? surfaceContainerHighest : surfaceContainer;

  /// Teks petunjuk di kolom isian.
  Color get hint => _dark ? outline : outlineVariant;

  /// Garis tipis kartu dan pemisah.
  Color get hairline => _dark ? outlineVariant : surfaceContainerHigh;

  /// Berhasil / tepat waktu.
  Color get success =>
      _dark ? const Color(0xFF8FD8A4) : const Color(0xFF1B6E3A);
  Color get successContainer =>
      _dark ? const Color(0xFF0F3D22) : const Color(0xFFDDF3E4);

  /// Perlu perhatian (terlambat, menunggu validasi).
  Color get warning => _dark ? tertiary : const Color(0xFF8A5A00);

  /// Titik status "Menunggu validasi", cukup pekat di atas kartu.
  Color get pending => _dark ? tertiary : const Color(0xFFE0A100);
}
