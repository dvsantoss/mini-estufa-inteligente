import 'package:estufa/ui/auth/new_password_view_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'fake_auth_repository.dart';

void main() {
  late FakeAuthRepository auth;
  late NewPasswordViewModel form;

  setUp(() {
    auth = FakeAuthRepository(currentUser: testUser);
    form = NewPasswordViewModel(auth);
  });

  test('só salva com a senha mínima', () async {
    form.setPassword('12345');
    expect(form.canSubmit, isFalse);
    await form.submit();
    expect(auth.calls, isEmpty);

    form.setPassword('123456');
    await form.submit();
    expect(auth.calls, ['updatePassword']);
    expect(form.isSaving, isFalse);
    expect(form.error, isNull);
  });

  test('erro ao salvar vira mensagem', () async {
    form.setPassword('123456');

    auth.failWith = const AuthException('x', code: 'same_password');
    await form.submit();
    expect(form.error, 'A senha nova precisa ser diferente da antiga.');

    auth.failWith = Exception('x');
    await form.submit();
    expect(form.error, 'Não foi possível salvar a senha.');
  });

  test('sair encerra a sessão aberta pelo link', () async {
    await form.leave();
    expect(auth.calls, ['signOut']);
    expect(form.isLeaving, isFalse);
  });

  test('descartado no meio do salvamento não quebra', () async {
    form.setPassword('123456');
    final pending = form.submit();
    form.dispose();
    await pending;
  });
}
