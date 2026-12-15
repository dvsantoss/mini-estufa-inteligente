import '../../domain/models/failures.dart';

// fallback cobre erro desconhecido (ex.: 'Não foi possível salvar a senha.')
String authErrorMessage(
  Object error, {
  String fallback = 'Não foi possível entrar.',
}) {
  if (error is! AuthFailure) return fallback;

  return switch (error.reason) {
    AuthFailureReason.offline => 'Sem conexão com o servidor.',
    AuthFailureReason.invalidCredentials => 'E-mail ou senha incorretos.',
    AuthFailureReason.emailInUse => 'Já existe uma conta com esse e-mail.',
    AuthFailureReason.weakPassword =>
      'Senha fraca: use pelo menos 6 caracteres.',
    AuthFailureReason.invalidEmail => 'E-mail inválido.',
    AuthFailureReason.emailNotConfirmed => 'Confirme o e-mail antes de entrar.',
    AuthFailureReason.tooManyRequests => 'Muitas tentativas. Aguarde um pouco.',
    AuthFailureReason.tooManyEmails =>
      'Muitos e-mails enviados. Aguarde um pouco e tente de novo.',
    AuthFailureReason.samePassword =>
      'A senha nova precisa ser diferente da antiga.',
    AuthFailureReason.signupDisabled =>
      'Cadastro fechado. Peça acesso ao responsável.',
    AuthFailureReason.unknown => fallback,
  };
}
