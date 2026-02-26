import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/local/database_provider.dart';
import '../../../data/repositories/auth_repository.dart';

class AuthState {
  final String? currentCashierName;
  final bool isDemo;
  final bool isAuthenticated;

  const AuthState({
    this.currentCashierName,
    this.isDemo = false,
    this.isAuthenticated = false,
  });

  AuthState copyWith({
    String? currentCashierName,
    bool? isDemo,
    bool? isAuthenticated,
  }) {
    return AuthState(
      currentCashierName: currentCashierName ?? this.currentCashierName,
      isDemo: isDemo ?? this.isDemo,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthRepository _authRepository;

  AuthNotifier(this._authRepository) : super(const AuthState());

  Future<bool> verifyPin(String name, String pin) async {
    final verified = await _authRepository.verifyPin(name, pin);
    if (verified) {
      state = AuthState(
        currentCashierName: name,
        isDemo: false,
        isAuthenticated: true,
      );
    }
    return verified;
  }

  void enterDemoMode() {
    state = const AuthState(
      currentCashierName: 'Demo User',
      isDemo: true,
      isAuthenticated: true,
    );
  }

  void logout() {
    state = const AuthState();
  }

  String get currentCashierName =>
      state.currentCashierName ?? 'Unknown';
}

final authProvider =
    StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref.read(authRepositoryProvider));
});
