import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/local/database_provider.dart';
import '../../../data/remote/supabase_config.dart';
import '../../../data/repositories/auth_repository.dart';

class AuthState {
  final String? currentCashierName;
  final bool isDemo;
  final bool isAuthenticated;
  final String? role; // 'owner', 'cashier', or null
  final String? supabaseUserId;

  const AuthState({
    this.currentCashierName,
    this.isDemo = false,
    this.isAuthenticated = false,
    this.role,
    this.supabaseUserId,
  });

  AuthState copyWith({
    String? currentCashierName,
    bool? isDemo,
    bool? isAuthenticated,
    String? role,
    String? supabaseUserId,
  }) {
    return AuthState(
      currentCashierName: currentCashierName ?? this.currentCashierName,
      isDemo: isDemo ?? this.isDemo,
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
          syncService.setDemoMode(false);
          await syncService.syncAll();
        }
        state = AuthState(
          currentCashierName: email.split('@').first,
          isDemo: false,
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
        syncService.setDemoMode(false);
        await syncService.syncAll();
      }
      state = AuthState(
        currentCashierName: name,
        isDemo: false,
        isAuthenticated: true,
        role: 'cashier',
        supabaseUserId: null,
      );
    }
    return verified;
  }

  void enterDemoMode() {
    final syncService = _ref.read(syncServiceProvider);
    syncService?.setDemoMode(true);
    state = const AuthState(
      currentCashierName: 'Demo User',
      isDemo: true,
      isAuthenticated: true,
      role: 'owner',
    );
  }

  void logout() {
    if (SupabaseConfig.isConfigured) {
      SupabaseConfig.client.auth.signOut();
    }
    final syncService = _ref.read(syncServiceProvider);
    syncService?.setDemoMode(false);
    state = const AuthState();
  }

  /// Restores auth state from an existing Supabase session (e.g. on app restart).
  void restoreSession(String userId) {
    final syncService = _ref.read(syncServiceProvider);
    syncService?.setDemoMode(false);
    state = AuthState(
      currentCashierName: 'Owner',
      isDemo: false,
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
