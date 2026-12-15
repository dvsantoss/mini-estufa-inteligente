import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/models/app_user.dart';
import '../../domain/models/auth_change.dart';
import '../services/auth_service.dart';

class AuthRepository {
  AuthRepository(this._service);

  final AuthService _service;

  AppUser? get currentUser => _toAppUser(_service.currentUser);

  // Emite a cada mudança de sessão; user null = deslogado
  Stream<AuthChange> watchChanges() => _service.onAuthStateChange().map(
    (state) => AuthChange(
      _toAppUser(state.session?.user),
      kind: switch (state.event) {
        AuthChangeEvent.passwordRecovery => AuthChangeKind.passwordRecovery,
        AuthChangeEvent.userUpdated => AuthChangeKind.userUpdated,
        _ => AuthChangeKind.session,
      },
    ),
  );

  Future<bool> signInWithGoogle() => _service.signInWithGoogle();

  Future<void> signIn(String email, String password) =>
      _service.signIn(email.trim(), password);

  Future<void> signUp(String email, String password) =>
      _service.signUp(email.trim(), password);

  Future<void> resetPassword(String email) =>
      _service.resetPassword(email.trim());

  Future<void> updatePassword(String password) =>
      _service.updatePassword(password);

  Future<void> signOut() => _service.signOut();

  static AppUser? _toAppUser(User? user) =>
      user == null ? null : AppUser(id: user.id, email: user.email ?? '');
}
