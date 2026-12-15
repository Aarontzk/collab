import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:collab/utils/app_assets.dart';
import 'package:collab/utils/theme.dart';
import 'package:collab/widgets/auth_backdrop.dart';

/// Layar pembuka berisi logo saja, gayanya mengikuti cover (Figma: AZKA/Welcome).
/// Tampil sebentar lalu pindah ke [next] dengan efek pudar.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({
    super.key,
    required this.next,
    this.duration = const Duration(milliseconds: 1500),
  });

  final Widget next;
  final Duration duration;

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  @override
  void initState() {
    super.initState();
    Future<void>.delayed(widget.duration, _goNext);
  }

  void _goNext() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 400),
        pageBuilder: (_, _, _) => widget.next,
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => const WelcomeView();
}

/// Tampilan layar pembuka tanpa logika navigasi, supaya bisa dites.
/// Latar gelap dengan pendar brand, sama dengan layar Get Started sesudahnya.
class WelcomeView extends StatelessWidget {
  const WelcomeView({super.key});

  static const _logoSize = 112.0;

  @override
  Widget build(BuildContext context) {
    final theme = authTheme(context);
    final cs = theme.colorScheme;
    return Theme(
      data: theme,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: authOverlayStyle(theme),
        child: Scaffold(
          backgroundColor: cs.surface,
          body: LayoutBuilder(
            builder: (context, box) => Stack(
              alignment: Alignment.center,
              children: [
                BrandGlow(size: box.maxWidth * 1.4),
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Image.asset(
                        AppAssets.logoMark,
                        key: const Key('welcome-logo'),
                        width: _logoSize,
                        height: _logoSize,
                        excludeFromSemantics: true,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Collab',
                        style: TextStyle(
                          fontFamily: AppFonts.text,
                          fontWeight: FontWeight.w800,
                          fontSize: 40,
                          height: 1.2,
                          letterSpacing: -1,
                          color: cs.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
