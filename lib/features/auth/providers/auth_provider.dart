import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/local_session.dart';
import '../../../data/local/database_provider.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../pos/providers/cart_provider.dart';
import '../../checkout/providers/checkout_provider.dart';

class AuthState {
  const AuthState([this.identity]);

  final LocalIdentity? identity;
  bool get isAuthenticated => identity != null;
  String? get currentCashierName => identity?.name;
  String? get role => identity?.role.name;
}

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier(
    this._repository,
    this._session,
    this._clearCart,
    this._onOwnerSignIn,
  ) : super(const AuthState());

  final AuthRepository _repository;
  final LocalSession _session;
  final void Function() _clearCart;
  final Future<void> Function() _onOwnerSignIn;
  Timer? _expiration;
  bool _signingIn = false;

  Future<bool> signInOwner(String password) =>
      _signIn(() => _repository.signInOwner(password));

  Future<bool> verifyPin(String name, String pin) =>
      _signIn(() => _repository.signInCashier(name, pin));

  Future<bool> _signIn(Future<LocalIdentity?> Function() signIn) async {
    if (_signingIn || state.isAuthenticated) return false;
    _signingIn = true;
    try {
      final identity = await signIn();
      if (identity == null) return false;
      if (identity.isOwner) {
        await _onOwnerSignIn();
      }
      _expiration?.cancel();
      _expiration = Timer(LocalSession.lifetime, logout);
      state = AuthState(identity);
      return true;
    } finally {
      _signingIn = false;
    }
  }

  void logout() {
    _expiration?.cancel();
    _session.end();
    _clearCart();
    state = const AuthState();
  }

  @override
  void dispose() {
    _expiration?.cancel();
    _session.end();
    super.dispose();
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(
    ref.watch(authRepositoryProvider),
    ref.watch(localSessionProvider),
    () {
      ref.read(cartProvider.notifier).clear();
      ref.read(activeDraftProvider.notifier).state = null;
      ref.invalidate(checkoutProvider);
    },
    () async {
      final seeded = await ref.read(demoDataServiceProvider).seedIfNeeded();
      if (seeded) {
        ref.invalidate(demoActiveProvider);
        ref.invalidate(categoriesProvider);
      }
    },
  );
});

final ownerConfiguredProvider = FutureProvider<bool>((ref) {
  return ref.watch(authRepositoryProvider).hasOwner();
});
