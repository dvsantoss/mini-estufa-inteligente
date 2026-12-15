/// Falha ao ler ou gravar dados; [detail] é a mensagem do servidor, se houver.
///
/// Os repositórios traduzem os erros do Supabase para estas classes, assim a
/// UI não depende do pacote do backend.
class DataFailure implements Exception {
  const DataFailure([this.detail]);

  final String? detail;
}

enum AuthFailureReason {
  offline,
  invalidCredentials,
  emailInUse,
  weakPassword,
  invalidEmail,
  emailNotConfirmed,
  tooManyRequests,
  tooManyEmails,
  samePassword,
  signupDisabled,
  unknown,
}

class AuthFailure implements Exception {
  const AuthFailure(this.reason);

  final AuthFailureReason reason;
}
