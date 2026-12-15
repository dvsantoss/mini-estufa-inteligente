import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/models/app_user.dart';
import '../../domain/models/auth_change.dart';
import '../../domain/models/failures.dart';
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

  Future<bool> signInWithGoogle() => _guard(_service.signInWithGoogle);

  Future<void> signIn(String email, String password) =>
      _guard(() => _service.signIn(email.trim(), password));

  Future<void> signUp(String email, String password) =>
      _guard(() => _service.signUp(email.trim(), password));

  Future<void> resetPassword(String email) =>
      _guard(() => _service.resetPassword(email.trim()));

  Future<void> updatePassword(String password) =>
      _guard(() => _service.updatePassword(password));

  Future<void> signOut() => _guard(_service.signOut);

  // Códigos do Supabase Auth: https://supabase.com/docs/guides/auth/debugging/error-codes
  static Object toFailure(Object error) {
    // Vem antes porque também é uma AuthException
    if (error is AuthRetryableFetchException) {
      return const AuthFailure(AuthFailureReason.offline);
    }
    if (error is! AuthException) return error;

    return AuthFailure(switch (error.code) {
      'invalid_credentials' => AuthFailureReason.invalidCredentials,
      'user_already_exists' || 'email_exists' => AuthFailureReason.emailInUse,
      'weak_password' => AuthFailureReason.weakPassword,
      'email_address_invalid' => AuthFailureReason.invalidEmail,
      'email_not_confirmed' => AuthFailureReason.emailNotConfirmed,
      'over_request_rate_limit' => AuthFailureReason.tooManyRequests,
      'over_email_send_rate_limit' => AuthFailureReason.tooManyEmails,
      'same_password' => AuthFailureReason.samePassword,
      'signup_disabled' => AuthFailureReason.signupDisabled,
      _ => AuthFailureReason.unknown,
    });
  }

  static Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } catch (error, stackTrace) {
      Error.throwWithStackTrace(toFailure(error), stackTrace);
    }
  }

  static AppUser? _toAppUser(User? user) =>
      user == null ? null : AppUser(id: user.id, email: user.email ?? '');
}
