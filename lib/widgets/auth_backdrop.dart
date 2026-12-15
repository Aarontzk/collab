import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:collab/utils/theme.dart';

/// Tema layar pembuka, Get Started, dan masuk. Ikut terang/gelap dari
/// [context], dengan tombol lebih tinggi dan tombol sekunder berupa blok.
ThemeData authTheme(BuildContext context) {
  final base = Theme.of(context).brightness == Brightness.dark
      ? collabDarkTheme
      : collabTheme;
  final cs = base.colorScheme;
  const tall = WidgetStatePropertyAll(Size(64, 52));
  return base.copyWith(
    filledButtonTheme: FilledButtonThemeData(
      style: base.filledButtonTheme.style?.copyWith(minimumSize: tall),
    ),
    // Tombol sekunder berupa blok gelap tanpa garis, seperti referensi.
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: base.outlinedButtonTheme.style?.copyWith(
        minimumSize: tall,
        backgroundColor: WidgetStatePropertyAll(cs.surfaceContainerHigh),
        foregroundColor: WidgetStatePropertyAll(cs.onSurface),
        side: const WidgetStatePropertyAll(BorderSide.none),
      ),
    ),
  );
}

/// Pendar bulat warna brand di belakang judul, digambar di atas foto supaya
/// warnanya menyambung tanpa batas.
class BrandGlow extends StatelessWidget {
  const BrandGlow({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dark = cs.brightness == Brightness.dark;
    return IgnorePointer(
      child: SizedBox.square(
        dimension: size,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                // Transparan karena digambar di atas foto hero.
                dark
                    ? cs.primary.withValues(alpha: 0.34)
                    : cs.primaryContainer.withValues(alpha: 0.6),
                cs.primaryContainer.withValues(alpha: dark ? 0.22 : 0.28),
                cs.primaryContainer.withValues(alpha: 0),
              ],
              stops: const [0, 0.45, 1],
            ),
          ),
        ),
      ),
    );
  }
}

/// Foto hero yang tepinya memudar ke latar dan diberi rona brand.
class FadedPhoto extends StatelessWidget {
  const FadedPhoto({
    super.key,
    required this.asset,
    this.fadeTop = 0.3,
    this.fadeBottom = 0.75,
    this.alignment = Alignment.center,
  });

  final String asset;

  /// Batas pudar atas dan bawah (0..1 dari tinggi foto).
  final double fadeTop;
  final double fadeBottom;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    // Pudar dibuat dengan gradasi warna latar di atas foto, bukan
    // ShaderMask: di web ShaderMask meninggalkan garis 1px di tepi foto.
    final clear = cs.surface.withValues(alpha: 0);
    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        clipBehavior: Clip.none,
        children: [
          ClipRect(
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  asset,
                  fit: BoxFit.cover,
                  alignment: alignment,
                  excludeFromSemantics: true,
                ),
                // Rona brand dan sedikit gelap supaya teks di atasnya terbaca.
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        cs.surface.withValues(alpha: 0.3),
                        cs.primaryContainer.withValues(alpha: 0.45),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Dilebihkan 2px supaya tepi foto yang jatuh di tengah piksel
          // tertutup, tidak tampil sebagai garis tipis.
          Positioned(
            left: 0,
            right: 0,
            top: -2,
            bottom: -2,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    if (fadeTop > 0) cs.surface,
                    clear,
                    clear,
                    cs.surface,
                  ],
                  stops: [if (fadeTop > 0) 0, fadeTop, fadeBottom, 1],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bintang empat sudut kecil sebagai hiasan.
class Sparkles extends StatelessWidget {
  const Sparkles({super.key, required this.points});

  /// Posisi relatif (0..1) dan ukuran tiap bintang.
  final List<SparklePoint> points;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(
        size: Size.infinite,
        painter: _SparklePainter(
          points,
          _sparkleColor(Theme.of(context).colorScheme),
        ),
      ),
    );
  }
}

class SparklePoint {
  const SparklePoint(this.x, this.y, this.size);
  final double x;
  final double y;
  final double size;
}

class _SparklePainter extends CustomPainter {
  _SparklePainter(this.points, this.color);

  final List<SparklePoint> points;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in points) {
      final r = p.size;
      final c = Offset(p.x * size.width, p.y * size.height);
      final k = r * 0.22;
      final path = Path()
        ..moveTo(c.dx, c.dy - r)
        ..quadraticBezierTo(c.dx + k, c.dy - k, c.dx + r, c.dy)
        ..quadraticBezierTo(c.dx + k, c.dy + k, c.dx, c.dy + r)
        ..quadraticBezierTo(c.dx - k, c.dy + k, c.dx - r, c.dy)
        ..quadraticBezierTo(c.dx - k, c.dy - k, c.dx, c.dy - r)
        ..close();
      canvas.drawPath(path, Paint()..color = color.withValues(alpha: 0.6));
    }
  }

  @override
  bool shouldRepaint(_SparklePainter old) =>
      old.points != points || old.color != color;
}

/// Bintang terang di latar gelap, biru brand di latar terang.
Color _sparkleColor(ColorScheme cs) =>
    cs.brightness == Brightness.dark ? cs.primaryFixed : cs.primary;

/// Ikon status bar putih di latar gelap, gelap di latar terang.
SystemUiOverlayStyle authOverlayStyle(ThemeData theme) =>
    theme.brightness == Brightness.dark
    ? SystemUiOverlayStyle.light
    : SystemUiOverlayStyle.dark;
