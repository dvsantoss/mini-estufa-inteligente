import 'package:flutter/foundation.dart';

import '../../data/repositories/auth_repository.dart';
import 'auth_errors.dart';

enum EmailAuthMode { signIn, signUp, resetPassword }

/// Tela de login: Google, entrar com e-mail, criar conta e esqueci a senha.
///
/// Não navega: quando a sessão nasce, o SessionViewModel troca a tela.
class LoginViewModel extends ChangeNotifier {
  LoginViewModel(this._repository);

  final AuthRepository _repository;

  // Mínimo padrão do Supabase Auth
  static const minPasswordLength = 6;

  EmailAuthMode mode = EmailAuthMode.signIn;
  String email = '';
  String password = '';
  bool isPasswordVisible = false;
  bool isLoading = false;
  String? error;
  // Aviso de sucesso (ex.: link de senha enviado)
  String? notice;

  // O login troca a árvore e descarta este view model no meio do await
  bool _disposed = false;

  bool get isSignUp => mode == EmailAuthMode.signUp;

  bool get isResetPassword => mode == EmailAuthMode.resetPassword;

  // Recuperar a senha só pede o e-mail
  bool get canSubmit =>
      !isLoading &&
      email.trim().contains('@') &&
      (isResetPassword || password.length >= minPasswordLength);

  // Prepara o formulário de e-mail no modo pedido
  void startEmail(EmailAuthMode value) {
    mode = value;
    password = '';
    isPasswordVisible = false;
    error = null;
    notice = null;
    notifyListeners();
  }

  void setEmail(String value) {
    email = value;
    notifyListeners();
  }

  void setPassword(String value) {
    password = value;
    notifyListeners();
  }

  void togglePasswordVisibility() {
    isPasswordVisible = !isPasswordVisible;
    notifyListeners();
  }

  void clearError() {
    if (error == null) return;
    error = null;
    notifyListeners();
  }

  Future<void> submitEmail() async {
    if (!canSubmit) return;
    await switch (mode) {
      EmailAuthMode.signIn => _run(() => _repository.signIn(email, password)),
      EmailAuthMode.signUp => _run(() => _repository.signUp(email, password)),
      EmailAuthMode.resetPassword => _sendResetLink(),
    };
  }

  // O Supabase responde igual se o e-mail não tem conta, para não revelar quem é cadastrado
  Future<void> _sendResetLink() => _run(() async {
    notice = null;
    await _repository.resetPassword(email);
    notice =
        'Se existir uma conta com ${email.trim()}, enviamos um link para '
        'criar uma senha nova. Abra o e-mail neste celular.';
  }, fallback: 'Não foi possível enviar o e-mail.');

  // O loading só cobre abrir o navegador; fechar sem escolher conta não trava a tela
  Future<void> signInWithGoogle() => _run(() async {
    final opened = await _repository.signInWithGoogle();
    if (!opened) throw Exception('navegador não abriu');
  }, fallback: 'Não foi possível abrir o login do Google.');

  Future<void> _run(Future<void> Function() action, {String? fallback}) async {
    if (isLoading) return;
    isLoading = true;
    error = null;
    notifyListeners();

    try {
      await action();
    } catch (cause) {
      error = fallback == null
          ? authErrorMessage(cause)
          : authErrorMessage(cause, fallback: fallback);
    } finally {
      isLoading = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
