import 'package:estufa/ui/auth/auth_errors.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  String messageFor(String code) =>
      authErrorMessage(AuthException('x', code: code));

  test('traduz os códigos do Supabase Auth', () {
    expect(messageFor('invalid_credentials'), 'E-mail ou senha incorretos.');
    expect(
      messageFor('user_already_exists'),
      'Já existe uma conta com esse e-mail.',
    );
    expect(messageFor('email_exists'), 'Já existe uma conta com esse e-mail.');
    expect(
      messageFor('weak_password'),
      'Senha fraca: use pelo menos 6 caracteres.',
    );
    expect(messageFor('email_address_invalid'), 'E-mail inválido.');
    expect(
      messageFor('over_request_rate_limit'),
      'Muitas tentativas. Aguarde um pouco.',
    );
    expect(
      messageFor('same_password'),
      'A senha nova precisa ser diferente da antiga.',
    );
    expect(
      messageFor('signup_disabled'),
      'Cadastro fechado. Peça acesso ao responsável.',
    );
  });

  test('sem rede vira mensagem de conexão', () {
    expect(
      authErrorMessage(AuthRetryableFetchException()),
      'Sem conexão com o servidor.',
    );
  });

  test('código desconhecido ou erro qualquer cai na mensagem genérica', () {
    expect(messageFor('algo_novo'), 'Não foi possível entrar.');
    expect(authErrorMessage(Exception('x')), 'Não foi possível entrar.');
    expect(authErrorMessage(Exception('x'), fallback: 'Falhou.'), 'Falhou.');
  });
}
