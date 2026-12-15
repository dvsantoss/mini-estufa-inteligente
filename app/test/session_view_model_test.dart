import 'package:estufa/domain/models/auth_change.dart';
import 'package:estufa/ui/auth/session_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_auth_repository.dart';

void main() {
  test('começa com o usuário restaurado da sessão salva', () {
    final session = SessionViewModel(FakeAuthRepository(currentUser: testUser));
    expect(session.isSignedIn, isTrue);
    expect(session.user?.email, 'davi@email.com');
  });

  test('segue o stream de login e logout', () async {
    final auth = FakeAuthRepository();
    final session = SessionViewModel(auth)..start();
    var notifications = 0;
    session.addListener(() => notifications++);

    auth.emit(testUser);
    await pumpEventQueue();
    expect(session.isSignedIn, isTrue);

    // Renovação de token: mesmo usuário, sem trocar a tela
    auth.emit(testUser);
    await pumpEventQueue();
    expect(notifications, 1);

    auth.emit(null);
    await pumpEventQueue();
    expect(session.isSignedIn, isFalse);
    expect(notifications, 2);

    session.dispose();
  });

  test('link de senha pede senha nova até salvar', () async {
    final auth = FakeAuthRepository();
    final session = SessionViewModel(auth)..start();
    var notifications = 0;
    session.addListener(() => notifications++);

    auth.emit(testUser, kind: AuthChangeKind.passwordRecovery);
    await pumpEventQueue();
    expect(session.isSignedIn, isTrue);
    expect(session.isRecoveringPassword, isTrue);

    // Renovação de token no meio não libera o app
    auth.emit(testUser);
    await pumpEventQueue();
    expect(session.isRecoveringPassword, isTrue);
    expect(notifications, 1);

    await auth.updatePassword('nova123');
    await pumpEventQueue();
    expect(session.isRecoveringPassword, isFalse);
    expect(notifications, 2);

    session.dispose();
  });

  test('sair durante a recuperação encerra o modo senha nova', () async {
    final auth = FakeAuthRepository();
    final session = SessionViewModel(auth)..start();

    auth.emit(testUser, kind: AuthChangeKind.passwordRecovery);
    await pumpEventQueue();
    auth.emit(null);
    await pumpEventQueue();
    expect(session.isRecoveringPassword, isFalse);

    // Logar depois não reabre a tela de senha nova
    auth.emit(testUser);
    await pumpEventQueue();
    expect(session.isRecoveringPassword, isFalse);

    session.dispose();
  });

  test('signOut chama o repository e mostra erro se falhar', () async {
    final auth = FakeAuthRepository(currentUser: testUser);
    final session = SessionViewModel(auth)..start();

    auth.failWith = Exception('sem rede');
    await session.signOut();
    expect(session.lastError, 'Não foi possível sair.');
    expect(session.isSigningOut, isFalse);

    auth.failWith = null;
    await session.signOut();
    await pumpEventQueue();
    expect(session.lastError, isNull);
    expect(session.isSignedIn, isFalse);
    expect(auth.calls, ['signOut', 'signOut']);

    session.dispose();
  });
}
