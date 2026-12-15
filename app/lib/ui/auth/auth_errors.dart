import 'package:supabase_flutter/supabase_flutter.dart';

// Códigos do Supabase Auth: https://supabase.com/docs/guides/auth/debugging/error-codes
// fallback cobre erro desconhecido (ex.: 'Não foi possível salvar a senha.')
String authErrorMessage(
  Object error, {
  String fallback = 'Não foi possível entrar.',
}) {
  if (error is AuthRetryableFetchException) {
    return 'Sem conexão com o servidor.';
  }
  if (error is! AuthException) return fallback;

  return switch (error.code) {
    'invalid_credentials' => 'E-mail ou senha incorretos.',
    'user_already_exists' ||
    'email_exists' => 'Já existe uma conta com esse e-mail.',
    'weak_password' => 'Senha fraca: use pelo menos 6 caracteres.',
    'email_address_invalid' => 'E-mail inválido.',
    'email_not_confirmed' => 'Confirme o e-mail antes de entrar.',
    'over_request_rate_limit' => 'Muitas tentativas. Aguarde um pouco.',
    'over_email_send_rate_limit' =>
      'Muitos e-mails enviados. Aguarde um pouco e tente de novo.',
    'same_password' => 'A senha nova precisa ser diferente da antiga.',
    'signup_disabled' => 'Cadastro fechado. Peça acesso ao responsável.',
    _ => fallback,
  };
}
