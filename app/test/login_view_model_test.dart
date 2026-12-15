import 'package:estufa/ui/auth/login_view_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'fake_auth_repository.dart';

void main() {
  late FakeAuthRepository auth;
  late LoginViewModel login;

  setUp(() {
    auth = FakeAuthRepository();
    login = LoginViewModel(auth);
  });

  test('só deixa enviar com e-mail e senha mínima', () {
    expect(login.canSubmit, isFalse);

    login.setEmail('davi@email.com');
    login.setPassword('12345');
    expect(login.canSubmit, isFalse);

    login.setPassword('123456');
    expect(login.canSubmit, isTrue);

    login.setEmail('davi');
    expect(login.canSubmit, isFalse);
  });

  test('entra ou cria conta conforme o modo', () async {
    login
      ..setEmail('davi@email.com')
      ..setPassword('123456');
    await login.submitEmail();

    login
      ..startEmail(EmailAuthMode.signUp)
      ..setPassword('123456');
    await login.submitEmail();

    expect(auth.calls, ['signIn davi@email.com', 'signUp davi@email.com']);
    expect(login.isLoading, isFalse);
    expect(login.error, isNull);
  });

  test('trocar de modo limpa senha e erro, mantém o e-mail', () async {
    login
      ..setEmail('davi@email.com')
      ..setPassword('123456');
    auth.failWith = const AuthException('x', code: 'invalid_credentials');
    await login.submitEmail();
    expect(login.error, 'E-mail ou senha incorretos.');

    login.startEmail(EmailAuthMode.signUp);
    expect(login.error, isNull);
    expect(login.password, isEmpty);
    expect(login.email, 'davi@email.com');
  });

  test(
    'Google: erro do Supabase traduzido, navegador fechado vira aviso',
    () async {
      auth.failWith = AuthRetryableFetchException();
      await login.signInWithGoogle();
      expect(login.error, 'Sem conexão com o servidor.');

      auth
        ..failWith = null
        ..googleOpens = false;
      await login.signInWithGoogle();
      expect(login.error, 'Não foi possível abrir o login do Google.');

      auth.googleOpens = true;
      await login.signInWithGoogle();
      expect(login.error, isNull);
      expect(login.isLoading, isFalse);
    },
  );

  test('esqueci a senha só pede o e-mail e avisa o envio', () async {
    login
      ..setEmail('davi@email.com')
      ..startEmail(EmailAuthMode.resetPassword);
    expect(login.canSubmit, isTrue);

    await login.submitEmail();
    expect(auth.calls, ['resetPassword davi@email.com']);
    expect(login.notice, contains('davi@email.com'));
    expect(login.error, isNull);

    // Voltar para entrar some com o aviso
    login.startEmail(EmailAuthMode.signIn);
    expect(login.notice, isNull);
  });

  test('esqueci a senha: erro traduzido e sem aviso de envio', () async {
    login
      ..setEmail('davi@email.com')
      ..startEmail(EmailAuthMode.resetPassword);

    auth.failWith = const AuthException(
      'x',
      code: 'over_email_send_rate_limit',
    );
    await login.submitEmail();
    expect(
      login.error,
      'Muitos e-mails enviados. Aguarde um pouco e tente de novo.',
    );
    expect(login.notice, isNull);

    auth.failWith = Exception('x');
    await login.submitEmail();
    expect(login.error, 'Não foi possível enviar o e-mail.');
  });

  test('descartado no meio do login não quebra', () async {
    login
      ..setEmail('davi@email.com')
      ..setPassword('123456');
    final pending = login.submitEmail();
    login.dispose();
    await pending;
  });
}
