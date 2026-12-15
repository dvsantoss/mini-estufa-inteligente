import 'package:estufa/data/repositories/auth_repository.dart';
import 'package:estufa/ui/auth/auth_errors.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  // Caminho completo: o repositório traduz o código e a UI escolhe a mensagem
  String messageFor(Object error) =>
      authErrorMessage(AuthRepository.toFailure(error));
  String messageForCode(String code) =>
      messageFor(AuthException('x', code: code));

  test('traduz os códigos do Supabase Auth', () {
    expect(
      messageForCode('invalid_credentials'),
      'E-mail ou senha incorretos.',
    );
    expect(
      messageForCode('user_already_exists'),
      'Já existe uma conta com esse e-mail.',
    );
    expect(
      messageForCode('email_exists'),
      'Já existe uma conta com esse e-mail.',
    );
    expect(
      messageForCode('weak_password'),
      'Senha fraca: use pelo menos 6 caracteres.',
    );
    expect(messageForCode('email_address_invalid'), 'E-mail inválido.');
    expect(
      messageForCode('over_request_rate_limit'),
      'Muitas tentativas. Aguarde um pouco.',
    );
    expect(
      messageForCode('same_password'),
      'A senha nova precisa ser diferente da antiga.',
    );
    expect(
      messageForCode('signup_disabled'),
      'Cadastro fechado. Peça acesso ao responsável.',
    );
  });

  test('sem rede vira mensagem de conexão', () {
    expect(
      messageFor(AuthRetryableFetchException()),
      'Sem conexão com o servidor.',
    );
  });

  test('código desconhecido ou erro qualquer cai na mensagem genérica', () {
    expect(messageForCode('algo_novo'), 'Não foi possível entrar.');
    expect(messageFor(Exception('x')), 'Não foi possível entrar.');
    expect(authErrorMessage(Exception('x'), fallback: 'Falhou.'), 'Falhou.');
  });
}
