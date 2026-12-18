import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/member.dart';
import '../../data/repositories/repositories.dart';
import '../../data/repositories/repository_providers.dart';

/// The member restored from a saved session before the app started.
/// main.dart overrides this; it is null in tests and on mock data.
final initialMemberProvider = Provider<Member?>((ref) => null);

/// True when the user arrived through an invite or password-reset link and
/// must choose a password before using the app.
final passwordSetupProvider = NotifierProvider<PasswordSetupController, bool>(
  PasswordSetupController.new,
);

class PasswordSetupController extends Notifier<bool> {
  /// main.dart overrides this when the start URL is an invite/recovery link.
  PasswordSetupController([this._initial = false]);

  final bool _initial;

  @override
  bool build() => _initial;

  void require() => state = true;
  void done() => state = false;
}

/// The signed-in member, or null when logged out. Permissions come from the
/// member's `permissionLevel` (profiles.level in Supabase).
final authControllerProvider = NotifierProvider<AuthController, Member?>(
  AuthController.new,
);

class AuthController extends Notifier<Member?> {
  StreamSubscription<AuthChange>? _subscription;

  @override
  Member? build() {
    final repo = ref.watch(authRepositoryProvider);
    _subscription = repo.changes.listen(_onAuthChange);
    ref.onDispose(() => _subscription?.cancel());
    return ref.read(initialMemberProvider);
  }

  Future<void> _onAuthChange(AuthChange change) async {
    switch (change) {
      case AuthChange.signedOut:
        state = null;
      case AuthChange.passwordRecovery:
        ref.read(passwordSetupProvider.notifier).require();
        await refreshMember();
      case AuthChange.signedIn:
        // E.g. a session created by an invite link.
        if (state == null) await refreshMember();
    }
  }

  Future<void> signIn({required String email, required String password}) async {
    state = await ref
        .read(authRepositoryProvider)
        .signIn(email: email, password: password);
  }

  /// Reloads the profile (level, title…) of the current session.
  Future<void> refreshMember() async {
    state = await ref.read(authRepositoryProvider).currentMember();
  }

  Future<void> signOut() async {
    await ref.read(authRepositoryProvider).signOut();
    ref.read(passwordSetupProvider.notifier).done();
    state = null;
  }

  Future<void> sendPasswordReset(String email) =>
      ref.read(authRepositoryProvider).sendPasswordReset(email);

  Future<void> setPassword(String password) async {
    await ref.read(authRepositoryProvider).updatePassword(password);
    final member = state;
    if (member != null && member.mustChangePassword) {
      // A spectator writes nothing (the admin never asks them to anyway).
      // backendProvider, not memberRepositoryProvider: that one depends on
      // this controller (it picks the read-only backend for spectators).
      if (member.permissionLevel != PermissionLevel.spectator) {
        await ref.read(backendProvider).clearMustChangePassword(member.id);
      }
      state = member.copyWith(mustChangePassword: false);
    }
    ref.read(passwordSetupProvider.notifier).done();
  }

  /// Debug builds only: test the app as another role. With Supabase the
  /// database still enforces the member's real level.
  void debugSetLevel(PermissionLevel level) {
    final member = state;
    if (member == null) return;
    state = member.copyWith(permissionLevel: level);
  }
}
