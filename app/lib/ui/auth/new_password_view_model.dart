import 'package:flutter/foundation.dart';

import '../../data/repositories/auth_repository.dart';
import 'auth_errors.dart';
import 'login_view_model.dart';

/// Senha nova depois do link de "esqueci a senha".
///
/// Não navega: ao salvar, o Supabase emite userUpdated e o SessionViewModel
/// abre o app.
class NewPasswordViewModel extends ChangeNotifier {
  NewPasswordViewModel(this._repository);

  final AuthRepository _repository;

  String password = '';
  bool isPasswordVisible = false;
  bool isSaving = false;
  bool isLeaving = false;
  String? error;

  // Salvar ou sair troca a árvore e descarta este view model no meio do await
  bool _disposed = false;

  bool get _isBusy => isSaving || isLeaving;

  bool get canSubmit =>
      !_isBusy && password.length >= LoginViewModel.minPasswordLength;

  void setPassword(String value) {
    password = value;
    notifyListeners();
  }

  void togglePasswordVisibility() {
    isPasswordVisible = !isPasswordVisible;
    notifyListeners();
  }

  Future<void> submit() async {
    if (!canSubmit) return;
    isSaving = true;
    error = null;
    notifyListeners();

    try {
      await _repository.updatePassword(password);
    } catch (cause) {
      error = authErrorMessage(
        cause,
        fallback: 'Não foi possível salvar a senha.',
      );
    } finally {
      isSaving = false;
      if (!_disposed) notifyListeners();
    }
  }

  // Desiste de trocar a senha: encerra a sessão aberta pelo link
  Future<void> leave() async {
    if (_isBusy) return;
    isLeaving = true;
    error = null;
    notifyListeners();

    try {
      await _repository.signOut();
    } catch (_) {
      error = 'Não foi possível sair.';
    } finally {
      isLeaving = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
