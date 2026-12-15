import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:collab/utils/app_assets.dart';
import 'package:collab/utils/theme.dart';
import 'package:collab/widgets/auth_backdrop.dart';
import 'package:collab/widgets/press_scale.dart';

/// Layar pertama untuk yang belum masuk: judul besar, foto hero, dan satu
/// tombol "Mulai" yang membuka halaman masuk.
class GetStartedScreen extends StatefulWidget {
  const GetStartedScreen({super.key, required this.onStart});

  final VoidCallback onStart;

  @override
  State<GetStartedScreen> createState() => _GetStartedScreenState();
}

class _GetStartedScreenState extends State<GetStartedScreen> {
  static const _headline = ['Kerja', 'Kelompok', 'Jadi Adil'];

  static const _sparkles = [
    SparklePoint(0.84, 0.10, 7),
    SparklePoint(0.70, 0.22, 4),
    SparklePoint(0.90, 0.36, 5),
    SparklePoint(0.12, 0.46, 5),
    SparklePoint(0.78, 0.50, 4),
    SparklePoint(0.28, 0.58, 3),
    SparklePoint(0.94, 0.62, 6),
  ];

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: authTheme(context),
      child: Builder(builder: _build),
    );
  }

  Widget _build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: authOverlayStyle(Theme.of(context)),
      child: Scaffold(
        backgroundColor: cs.surface,
        body: LayoutBuilder(
          builder: (context, box) => Stack(
            children: [
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: box.maxHeight * 0.62,
                child: FadedPhoto(
                  asset: AppAssets.heroGetStarted,
                  fadeTop: 0.32,
                  fadeBottom: 0.6,
                ),
              ),
              Positioned(
                left: -box.maxWidth * 0.35,
                top: box.maxHeight * 0.18,
                child: BrandGlow(size: box.maxWidth * 1.7),
              ),
              Positioned.fill(child: Sparkles(points: _sparkles)),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Lockup(color: cs.onSurface),
                      const SizedBox(height: 40),
                      for (final (i, line) in _headline.indexed)
                        Text(
                          line,
                          style: TextStyle(
                            fontFamily: AppFonts.text,
                            fontWeight: FontWeight.w800,
                            fontSize: 48,
                            height: 1.08,
                            letterSpacing: -1.4,
                            color: i == _headline.length - 1
                                ? cs.primary
                                : cs.onSurface,
                          ),
                        ),
                      const SizedBox(height: 16),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 300),
                        child: Text(
                          'Bagi tugas, absen rapat, dan pantau kontribusi '
                          'tiap anggota di satu tempat.',
                          style: text.bodyLarge?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ),
                      const Spacer(),
                      SizedBox(
                        width: double.infinity,
                        child: PressScale(
                          child: FilledButton(
                            onPressed: widget.onStart,
                            child: const Text('Mulai'),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Logo kecil + "Collab" di pojok kiri atas.
class _Lockup extends StatelessWidget {
  const _Lockup({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          AppAssets.logoMark,
          width: 28,
          height: 28,
          excludeFromSemantics: true,
        ),
        const SizedBox(width: 8),
        Text(
          'Collab',
          style: TextStyle(
            fontFamily: AppFonts.text,
            fontWeight: FontWeight.w800,
            fontSize: 20,
            height: 1,
            letterSpacing: -0.4,
            color: color,
          ),
        ),
      ],
    );
  }
}
