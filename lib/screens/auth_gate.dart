import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:collab/screens/get_started_screen.dart';
import 'package:collab/screens/groups_screen.dart';
import 'package:collab/screens/new_password_screen.dart';
import 'package:collab/services/auth_service.dart';
import 'package:collab/screens/login_screen.dart';

/// Menampilkan halaman login atau daftar kelompok sesuai status login.
/// Kalau app dibuka dari link "lupa kata sandi", tampilkan form kata sandi baru.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  final _repo = AuthService();
  late final StreamSubscription<AuthState> _sub;
  late Session? _session = _repo.currentSession;
  bool _recovering = false;

  /// Sudah menekan "Mulai" di layar Get Started.
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _sub = _repo.authChanges.listen((state) {
      if (!mounted) return;
      setState(() {
        _session = state.session;
        if (state.event == AuthChangeEvent.passwordRecovery) {
          _recovering = true;
        } else if (state.event == AuthChangeEvent.signedOut) {
          _recovering = false;
        }
      });
    });
  }

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_session == null) return _signedOut();
    if (_recovering) {
      return NewPasswordScreen(
        onDone: () => setState(() => _recovering = false),
      );
    }
    return const GroupsScreen();
  }

  /// Get Started dulu, lalu halaman masuk. Tombol kembali di halaman masuk
  /// membawa ke Get Started lagi, bukan menutup app.
  Widget _signedOut() {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 500),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0, 0.04),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      ),
      child: _started
          ? PopScope(
              key: const ValueKey('login'),
              canPop: false,
              onPopInvokedWithResult: (didPop, _) {
                if (!didPop) setState(() => _started = false);
              },
              child: const LoginScreen(),
            )
          : GetStartedScreen(
              key: const ValueKey('get-started'),
              onStart: () => setState(() => _started = true),
            ),
    );
  }
}
