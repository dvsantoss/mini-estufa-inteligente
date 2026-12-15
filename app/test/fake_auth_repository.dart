import 'dart:async';

import 'package:estufa/data/repositories/auth_repository.dart';
import 'package:estufa/domain/models/app_user.dart';
import 'package:estufa/domain/models/auth_change.dart';

const testUser = AppUser(id: 'u1', email: 'davi@email.com');

/// Auth em memória, compartilhado pelos testes de login e sessão.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this.currentUser});

  final _changes = StreamController<AuthChange>.broadcast();

  @override
  AppUser? currentUser;

  // Erro lançado pelas próximas chamadas (exceto watchChanges)
  Object? failWith;
  bool googleOpens = true;
  final calls = <String>[];

  // Simula o onAuthStateChange do Supabase
  void emit(AppUser? user, {AuthChangeKind kind = AuthChangeKind.session}) {
    currentUser = user;
    _changes.add(AuthChange(user, kind: kind));
  }

  @override
  Stream<AuthChange> watchChanges() => _changes.stream;

  @override
  Future<bool> signInWithGoogle() async {
    calls.add('google');
    _throwIfFailing();
    return googleOpens;
  }

  @override
  Future<void> signIn(String email, String password) async {
    calls.add('signIn $email');
    _throwIfFailing();
  }

  @override
  Future<void> signUp(String email, String password) async {
    calls.add('signUp $email');
    _throwIfFailing();
  }

  @override
  Future<void> resetPassword(String email) async {
    calls.add('resetPassword $email');
    _throwIfFailing();
  }

  @override
  Future<void> updatePassword(String password) async {
    calls.add('updatePassword');
    _throwIfFailing();
    emit(currentUser, kind: AuthChangeKind.userUpdated);
  }

  @override
  Future<void> signOut() async {
    calls.add('signOut');
    _throwIfFailing();
    emit(null);
  }

  void _throwIfFailing() {
    final error = failWith;
    if (error != null) throw error;
  }
}
