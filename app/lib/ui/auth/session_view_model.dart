import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/repositories/auth_repository.dart';
import '../../domain/models/app_user.dart';
import '../../domain/models/auth_change.dart';

/// Usuário da sessão atual; decide entre login, senha nova e o app.
class SessionViewModel extends ChangeNotifier {
  SessionViewModel(this._repository) : user = _repository.currentUser;

  final AuthRepository _repository;
  StreamSubscription<AuthChange>? _subscription;

  AppUser? user;
  bool isRecoveringPassword = false;
  bool isSigningOut = false;
  String? lastError;

  bool get isSignedIn => user != null;

  void start() {
    _subscription ??= _repository.watchChanges().listen((change) {
      final recovering = switch (change.kind) {
        AuthChangeKind.passwordRecovery => true,
        AuthChangeKind.userUpdated => false,
        // Renovar o token não encerra a recuperação; sair encerra
        AuthChangeKind.session => isRecoveringPassword && change.user != null,
      };

      // Renovar o token reemite o mesmo usuário; só troca a tela se mudou
      final changed =
          change.user?.id != user?.id || recovering != isRecoveringPassword;
      user = change.user;
      isRecoveringPassword = recovering;
      if (changed) notifyListeners();
    });
  }

  Future<void> signOut() async {
    isSigningOut = true;
    lastError = null;
    notifyListeners();

    try {
      await _repository.signOut();
    } catch (_) {
      lastError = 'Não foi possível sair.';
    } finally {
      isSigningOut = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
