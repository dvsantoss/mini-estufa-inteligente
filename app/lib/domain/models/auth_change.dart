import 'app_user.dart';

enum AuthChangeKind {
  // Login, logout, sessão restaurada ou token renovado
  session,
  // Voltou pelo link de "esqueci a senha": logado, mas precisa criar senha nova
  passwordRecovery,
  // Dados do usuário (ex.: senha) atualizados
  userUpdated,
}

/// Mudança de sessão vinda do Supabase Auth.
class AuthChange {
  const AuthChange(this.user, {this.kind = AuthChangeKind.session});

  final AppUser? user;
  final AuthChangeKind kind;
}
