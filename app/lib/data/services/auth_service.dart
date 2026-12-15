import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService {
  AuthService(this._client);

  final SupabaseClient _client;

  // Precisa bater com o intent-filter do AndroidManifest e com as Redirect URLs do painel
  static const redirectUrl = 'br.ufrn.eaj.estufa://login-callback';

  User? get currentUser => _client.auth.currentUser;

  Stream<AuthState> onAuthStateChange() => _client.auth.onAuthStateChange;

  // Abre o navegador; a sessão chega depois pelo deep link, via onAuthStateChange
  Future<bool> signInWithGoogle() => _client.auth.signInWithOAuth(
    OAuthProvider.google,
    redirectTo: redirectUrl,
  );

  Future<void> signIn(String email, String password) =>
      _client.auth.signInWithPassword(email: email, password: password);

  Future<void> signUp(String email, String password) =>
      _client.auth.signUp(email: email, password: password);

  // O link do e-mail volta pelo mesmo deep link do Google e dispara passwordRecovery
  Future<void> resetPassword(String email) =>
      _client.auth.resetPasswordForEmail(email, redirectTo: redirectUrl);

  Future<void> updatePassword(String password) =>
      _client.auth.updateUser(UserAttributes(password: password));

  Future<void> signOut() => _client.auth.signOut();
}
