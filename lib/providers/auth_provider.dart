import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/auth_service.dart';

/// State class for Authentication
enum AuthStatus { initial, authenticated, unauthenticated, error }

class AuthState {
  final AuthStatus status;
  final String? userId;
  final String? errorMessage;

  const AuthState({
    this.status = AuthStatus.initial,
    this.userId,
    this.errorMessage,
  });

  AuthState copyWith({
    AuthStatus? status,
    String? userId,
    String? errorMessage,
  }) {
    return AuthState(
      status: status ?? this.status,
      userId: userId ?? this.userId,
      errorMessage: errorMessage,
    );
  }
}

/// Controller for Authentication Logic
class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() {
    return const AuthState();
  }

  Future<void> checkAuth() async {
    try {
      final uid = await AuthService.getUserId();
      state = state.copyWith(status: AuthStatus.authenticated, userId: uid);
    } catch (e) {
      state = state.copyWith(
        status: AuthStatus.error,
        errorMessage: e.toString(),
      );
    }
  }

  Future<void> signInAnonymously() async {
    // Re-uses checkAuth logic essentially since getUserId signs in if needed
    await checkAuth();
  }
}

final authProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);
