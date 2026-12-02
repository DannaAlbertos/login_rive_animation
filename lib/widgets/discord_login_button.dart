import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Botón "Continuar con Discord" (Supabase Auth, OAuth 2.0).
///
/// Flujo: abre Discord en el navegador -> el usuario autoriza -> Supabase redirige
/// a la app con un deep link -> supabase_flutter crea la sesión y avisa por
/// onAuthStateChange -> se llama a [onSuccess].
class DiscordLoginButton extends StatefulWidget {
  final bool enabled;
  final VoidCallback onStart;
  final Future<void> Function() onSuccess;
  final VoidCallback onError;

  const DiscordLoginButton({
    super.key,
    this.enabled = true,
    required this.onStart,
    required this.onSuccess,
    required this.onError,
  });

  @override
  State<DiscordLoginButton> createState() => _DiscordLoginButtonState();
}

class _DiscordLoginButtonState extends State<DiscordLoginButton>
    with WidgetsBindingObserver {
  // Debe coincidir con el intent-filter del AndroidManifest y con
  // Supabase > Authentication > URL Configuration > Redirect URLs
  static const _redirect = 'io.supabase.flutter://login-callback/';
  static const _blurple = Color(0xFF5865F2);

  StreamSubscription<AuthState>? _sub;
  bool _loading = false;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _sub = Supabase.instance.client.auth.onAuthStateChange.listen((data) {
      if (data.event == AuthChangeEvent.signedIn && data.session != null) {
        _handleSignedIn();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sub?.cancel();
    super.dispose();
  }

  // Si el usuario cierra el navegador sin autorizar, se detiene el loading
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _loading) {
      Future.delayed(const Duration(seconds: 4), () {
        if (mounted && _loading && !_done) setState(() => _loading = false);
      });
    }
  }

  Future<void> _handleSignedIn() async {
    // Solo reacciona si el inicio de sesión lo pidió este botón
    if (_done || !_loading || !mounted) return;
    _done = true;
    setState(() => _loading = false);
    await widget.onSuccess();
  }

  Future<void> _start() async {
    if (_loading || !widget.enabled) return;
    widget.onStart();
    setState(() {
      _loading = true;
      _done = false;
    });

    try {
      final launched = await Supabase.instance.client.auth.signInWithOAuth(
        OAuthProvider.discord,
        redirectTo: _redirect,
        authScreenLaunchMode: LaunchMode.externalApplication,
      );
      if (!launched) throw Exception('No se pudo abrir Discord');
      // La sesión llega por onAuthStateChange cuando el usuario regresa a la app
    } catch (e) {
      if (kDebugMode) debugPrint('Discord sign-in error: $e');
      if (!mounted) return;
      setState(() => _loading = false);
      widget.onError();
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: _blurple,
          disabledBackgroundColor: _blurple.withOpacity(0.6),
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        onPressed: (_loading || !widget.enabled) ? null : _start,
        child: _loading
            ? const SizedBox(
                height: 22,
                width: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Colors.white,
                ),
              )
            : const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.sports_esports_rounded, size: 22),
                  SizedBox(width: 10),
                  Text(
                    'Continuar con Discord',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
      ),
    );
  }
}
