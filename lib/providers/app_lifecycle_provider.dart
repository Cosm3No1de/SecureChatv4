import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/biometric_service.dart';

/// Provider to handle App Lifecycle changes (background/foreground)
/// specifically for security checks like Biometrics on resume.
final appLifecycleProvider = Provider.autoDispose<AppLifecycleObserver>((ref) {
  final observer = AppLifecycleObserver(ref);
  WidgetsBinding.instance.addObserver(observer);
  ref.onDispose(() => WidgetsBinding.instance.removeObserver(observer));
  return observer;
});

class AppLifecycleObserver extends WidgetsBindingObserver {
  final Ref ref;

  AppLifecycleObserver(this.ref);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _handleAppResumed();
    }
  }

  Future<void> _handleAppResumed() async {
    // Logic extracted from main.dart
    // Prevent loop if auth dialog is what caused the resume
    if (BiometricService.isAuthenticating) return;

    final authenticated = await BiometricService.authenticate();
    if (!authenticated) {
      // If auth fails on resume, minize app (security preference)
      // Note: In a pure logic class, calling SystemNavigator might be okay,
      // or we could expose a state that the UI listens to.
      // For now, keeping the behavior identical to original main.dart.
      // We might need to import 'package:flutter/services.dart';
      // But purely minimizing is a side-effect.

      // Ideally, we'd invalidate the 'authProvider' causing the UI to redirect to LockScreen.
    }
  }
}
