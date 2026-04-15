import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/local/database_provider.dart';
import '../../../data/remote/supabase_config.dart';
import '../../../data/repositories/auth_repository.dart';

class AuthState {
  final String? currentCashierName;
  final bool isAuthenticated;
  final String? role; // 'owner', 'cashier', or null
  final String? supabaseUserId;

  const AuthState({
    this.currentCashierName,
    this.isAuthenticated = false,
    this.role,
    this.supabaseUserId,
  });

  AuthState copyWith({
    String? currentCashierName,
    bool? isAuthenticated,
    String? role,
    String? supabaseUserId,
  }) {
    return AuthState(
      currentCashierName: currentCashierName ?? this.currentCashierName,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      role: role ?? this.role,
      supabaseUserId: supabaseUserId ?? this.supabaseUserId,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  final Ref _ref;
  final AuthRepository _authRepository;

  AuthNotifier(this._ref, this._authRepository)
      : super(const AuthState());

  Future<bool> signInWithEmail(String email, String password) async {
    if (!SupabaseConfig.isConfigured) return false;

    try {
      final response = await SupabaseConfig.client.auth.signInWithPassword(
        email: email,
        password: password,
      );
      if (response.user != null) {
        final syncService = _ref.read(syncServiceProvider);
        if (syncService != null) {
          await syncService.start();
          await syncService.syncAll();
        }
        state = AuthState(
          currentCashierName: email.split('@').first,
          isAuthenticated: true,
          role: 'owner',
          supabaseUserId: response.user!.id,
        );
        return true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> signUpWithEmail(String email, String password) async {
    if (!SupabaseConfig.isConfigured) return false;

    try {
      final response = await SupabaseConfig.client.auth.signUp(
        email: email,
        password: password,
      );
      return response.user != null;
    } catch (_) {
      return false;
    }
  }

  Future<bool> verifyPin(String name, String pin) async {
    final verified = await _authRepository.verifyPin(name, pin);
    if (verified) {
      final syncService = _ref.read(syncServiceProvider);
      if (syncService != null) {
        await syncService.start();
        await syncService.syncAll();
      }
      state = AuthState(
        currentCashierName: name,
        isAuthenticated: true,
        role: 'cashier',
        supabaseUserId: null,
      );
    }
    return verified;
  }

  void logout() {
    if (SupabaseConfig.isConfigured) {
      SupabaseConfig.client.auth.signOut();
    }
    state = const AuthState();
  }

  /// Restores auth state from an existing Supabase session (e.g. on app restart).
  void restoreSession(String userId) {
    state = AuthState(
      currentCashierName: 'Owner',
      isAuthenticated: true,
      role: 'owner',
      supabaseUserId: userId,
    );
  }

  String get currentCashierName =>
      state.currentCashierName ?? 'Unknown';
}

final authProvider =
    StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref, ref.read(authRepositoryProvider));
});
