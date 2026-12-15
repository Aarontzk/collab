import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'package:collab/utils/app_roles.dart';
import 'package:collab/utils/material_theme.dart';

/// Palet app. Peran warnanya diambil dari Material Theme Builder
/// (core colors ITS: #243F81, #127BBE, #FDBB16), lihat material_theme.dart.
/// Pasangan warna (container + isi) dipakai apa adanya, jangan ditukar.
abstract final class ItsColors {
  static const blue = Color(0xFF4A5C92); // primary
  static const blueContainer = Color(0xFFDBE1FF);
  static const onBlueContainer = Color(0xFF314578);

  static const skyBlue = Color(0xFF30628C); // secondary
  static const skyContainer = Color(0xFFCEE5FF);
  static const onSkyContainer = Color(0xFF0F4A73);

  static const lightBlue = Color(0xFF9CCBFB); // secondaryFixedDim

  /// Kuning ITS asli dipertahankan sebagai aksen (bintang, sorotan).
  /// Tertiary hasil builder (#79590C) terlalu cokelat untuk peran itu.
  static const yellow = Color(0xFFFDBB16);
  static const yellowContainer = Color(0xFFFFDEA4); // tertiaryContainer
  static const onYellowContainer = Color(0xFF5D4200);

  static const ink = Color(0xFF1A1B21); // onSurface
  static const inkMuted = Color(0xFF45464F); // onSurfaceVariant
  static const inverseSurface = Color(0xFF2F3036);

  static const background = Colors.white;
  static const surfaceLow = Color(0xFFF4F3FA); // surfaceContainerLow
  static const surfaceContainer = Color(0xFFEEEDF4);
  static const border = Color(0xFFE8E7EF); // surfaceContainerHigh
}

/// Token shape dari koleksi variabel "Shape" (M3) di Figma.
abstract final class AppShape {
  static const extraSmall = 4.0;
  static const small = 8.0;
  static const medium = 12.0;
  static const large = 16.0;
  static const extraLarge = 28.0;
}

/// Skema warna dari Material Theme Builder (lihat material_theme.dart).
final _lightScheme = MaterialTheme.lightScheme().copyWith(
  // Latar app tetap putih bersih seperti di Figma.
  surface: Colors.white,
);
final _darkScheme = MaterialTheme.darkScheme();

/// Nama font family yang didaftarkan di pubspec.yaml (file di assets/fonts/).
abstract final class AppFonts {
  /// Plus Jakarta Sans: font buatan desainer Indonesia, untuk teks umum.
  static const text = 'PlusJakartaSans';

  /// Poppins: teks body (paragraf, isi list, isian form).
  static const body = 'Poppins';

  /// Roboto: font komponen kit M3 di Figma (tombol, chip).
  static const component = 'Roboto';
}

TextTheme _baseTextTheme(ColorScheme cs) =>
    ThemeData(useMaterial3: true, brightness: cs.brightness).textTheme.apply(
      fontFamily: AppFonts.text,
      bodyColor: cs.onSurface,
      displayColor: cs.onSurface,
    );

/// Tracking ikut ukuran (gaya Apple): judul besar dirapatkan -2%,
/// teks sedang 0, teks kecil sedikit dilonggarkan.
TextStyle? _tracked(TextStyle? style) {
  final size = style?.fontSize;
  if (style == null || size == null) return style;
  final spacing = size >= 20 ? -0.02 * size : (size <= 12 ? 0.1 : 0.0);
  return style.copyWith(
    letterSpacing: spacing,
    height: size >= 28 ? 1.1 : style.height,
  );
}

/// Judul pakai Plus Jakarta Sans, gaya body* pakai Poppins.
TextTheme _textThemeFor(ColorScheme cs) {
  final base = _baseTextTheme(cs);
  return base.copyWith(
    displayLarge: _tracked(base.displayLarge),
    displayMedium: _tracked(base.displayMedium),
    displaySmall: _tracked(base.displaySmall),
    headlineLarge: _tracked(base.headlineLarge),
    headlineMedium: _tracked(base.headlineMedium),
    headlineSmall: _tracked(base.headlineSmall),
    titleLarge: _tracked(base.titleLarge),
    titleMedium: _tracked(base.titleMedium),
    bodyLarge: _tracked(base.bodyLarge?.copyWith(fontFamily: AppFonts.body)),
    bodyMedium: _tracked(base.bodyMedium?.copyWith(fontFamily: AppFonts.body)),
    bodySmall: _tracked(base.bodySmall?.copyWith(fontFamily: AppFonts.body)),
  );
}

RoundedRectangleBorder _rounded(double radius, {BorderSide? side}) =>
    RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: side ?? BorderSide.none,
    );

OutlineInputBorder _inputBorder(Color color, [double width = 1]) =>
    OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppShape.medium),
      borderSide: BorderSide(color: color, width: width),
    );

/// Label tombol persis komponen Button ITS di Figma: Roboto Medium 14, tracking 0.1.
const _buttonText = TextStyle(
  fontFamily: AppFonts.component,
  fontSize: 14,
  height: 20 / 14,
  letterSpacing: 0.1,
  fontWeight: FontWeight.w500,
);

/// "Size=Small" komponen Button ITS: tinggi 40, padding 16, ikon 20.
const _buttonSize = Size(64, 40);
const _buttonPadding = EdgeInsets.symmetric(horizontal: 16);

/// Tema terang dan gelap app, dibangun dari skema warna yang sama.
final collabTheme = _buildTheme(_lightScheme);
final collabDarkTheme = _buildTheme(_darkScheme);

ThemeData _buildTheme(ColorScheme cs) {
  final text = _textThemeFor(cs);
  return ThemeData(
    useMaterial3: true,
    colorScheme: cs,
    textTheme: text.copyWith(
      headlineLarge: text.headlineLarge?.copyWith(fontWeight: FontWeight.w800),
      headlineSmall: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
      titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
    ),
    scaffoldBackgroundColor: cs.surface,
    // Transisi halaman gaya iOS di semua platform: masuk dari kanan, keluar
    // ke kanan lewat jalur yang sama, dan bisa diseret balik dari tepi kiri
    // (gerakan ikut jari dan kecepatannya, bisa dibatalkan di tengah jalan).
    pageTransitionsTheme: PageTransitionsTheme(
      builders: {
        for (final platform in TargetPlatform.values)
          platform: CupertinoPageTransitionsBuilder(),
      },
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: cs.surface,
      foregroundColor: cs.onSurface,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: text.titleLarge?.copyWith(
        fontSize: 17,
        fontWeight: FontWeight.w800,
        color: cs.primary,
      ),
    ),
    // Outlined card M3: putih, garis tipis, radius Large.
    cardTheme: CardThemeData(
      color: cs.card,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: _rounded(AppShape.large, side: BorderSide(color: cs.hairline)),
    ),
    // Tombol = komponen Button / Button - outline / Button - text ITS
    // (Type=Round, Size=Small). Ikuti Figma, jangan diubah sendiri.
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: _buttonSize,
        padding: _buttonPadding,
        shape: const StadiumBorder(),
        backgroundColor: cs.primary,
        foregroundColor: cs.onPrimary,
        iconSize: 20,
        textStyle: _buttonText,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: _buttonSize,
        padding: _buttonPadding,
        shape: const StadiumBorder(),
        foregroundColor: cs.onSurfaceVariant,
        iconColor: cs.onSurfaceVariant,
        iconSize: 20,
        side: BorderSide(color: cs.outlineVariant),
        textStyle: _buttonText,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: _buttonSize,
        padding: _buttonPadding,
        shape: const StadiumBorder(),
        foregroundColor: cs.primary,
        iconSize: 20,
        textStyle: _buttonText,
      ),
    ),
    // FAB "Tertiary container" dari komponen FAB ITS: kuning muda + isi gelap.
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: cs.tertiaryContainer,
      foregroundColor: cs.onTertiaryContainer,
      elevation: 3,
      shape: _rounded(AppShape.large),
      extendedTextStyle: _buttonText,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: cs.card,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: _inputBorder(cs.outlineVariant),
      enabledBorder: _inputBorder(cs.outlineVariant),
      focusedBorder: _inputBorder(cs.primary, 2),
    ),
    dropdownMenuTheme: DropdownMenuThemeData(
      menuStyle: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(cs.card),
        shape: WidgetStatePropertyAll(_rounded(AppShape.extraSmall)),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: cs.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      indicatorColor: cs.secondaryContainer,
      elevation: 0,
      height: 80,
      // Sama dengan Collab/Navigation bar di Figma: ikon garis abu tua,
      // label Plus Jakarta Sans SemiBold 12 (aktif lebih gelap).
      iconTheme: WidgetStatePropertyAll(
        IconThemeData(color: cs.onSurfaceVariant, size: 24),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontFamily: AppFonts.text,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: states.contains(WidgetState.selected)
              ? cs.onSurface
              : cs.onSurfaceVariant,
        ),
      ),
    ),
    chipTheme: ChipThemeData(
      shape: _rounded(AppShape.small),
      side: BorderSide(color: cs.outlineVariant),
      selectedColor: cs.secondaryContainer,
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        selectedBackgroundColor: cs.secondaryContainer,
        selectedForegroundColor: cs.onSecondaryContainer,
      ),
    ),
    listTileTheme: ListTileThemeData(shape: _rounded(AppShape.medium)),
    dividerTheme: DividerThemeData(color: cs.hairline, space: 1),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: cs.inverseSurface,
      shape: _rounded(AppShape.extraSmall),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: cs.card,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppShape.extraLarge),
        ),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: cs.card,
      surfaceTintColor: Colors.transparent,
      shape: _rounded(AppShape.extraLarge),
    ),
  );
}
