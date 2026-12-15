import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_theme.dart';
import '../core/widgets/notice_card.dart';
import 'auth_widgets.dart';
import 'login_view_model.dart';

/// Formulário de e-mail (entrar, criar conta ou esqueci a senha), com os campos da Ideia B.
class EmailAuthSheet extends StatelessWidget {
  const EmailAuthSheet({super.key});

  static Future<void> show(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
    ),
    builder: (_) => const EmailAuthSheet(),
  );

  @override
  Widget build(BuildContext context) {
    final login = context.watch<LoginViewModel>();

    final (title, submitLabel) = switch (login.mode) {
      EmailAuthMode.signIn => ('Entrar com e-mail', 'ENTRAR'),
      EmailAuthMode.signUp => ('Criar conta', 'CRIAR CONTA'),
      EmailAuthMode.resetPassword => ('Esqueci a senha', 'ENVIAR LINK'),
    };

    return Padding(
      // Sobe junto com o teclado
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 26),
        child: AutofillGroup(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: AppTextStyles.title()),
              if (login.isResetPassword) ...[
                const SizedBox(height: 8),
                const Text(
                  'Enviamos um link para o seu e-mail. Ao abrir, você cria '
                  'uma senha nova.',
                  style: TextStyle(fontSize: 14, color: AppColors.inkSoft),
                ),
              ],
              const SizedBox(height: 18),
              AuthField(
                label: 'E-MAIL',
                initialValue: login.email,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                textInputAction: login.isResetPassword
                    ? TextInputAction.done
                    : TextInputAction.next,
                onChanged: login.setEmail,
                onSubmitted: login.isResetPassword
                    ? (_) => login.submitEmail()
                    : null,
              ),
              if (!login.isResetPassword) ...[
                const SizedBox(height: 14),
                AuthField(
                  // Recria o campo ao trocar de modo para limpar a senha digitada
                  key: ValueKey(login.mode),
                  label: 'SENHA',
                  hint: login.isSignUp
                      ? 'MÍN. ${LoginViewModel.minPasswordLength} CARACTERES'
                      : null,
                  obscureText: !login.isPasswordVisible,
                  autofillHints: [
                    login.isSignUp
                        ? AutofillHints.newPassword
                        : AutofillHints.password,
                  ],
                  textInputAction: TextInputAction.done,
                  onChanged: login.setPassword,
                  onSubmitted: (_) => login.submitEmail(),
                  trailing: TextButton(
                    onPressed: login.togglePasswordVisibility,
                    child: Text(
                      login.isPasswordVisible ? 'OCULTAR' : 'MOSTRAR',
                      style: AppTextStyles.label(color: AppColors.green),
                    ),
                  ),
                ),
              ],
              if (login.mode == EmailAuthMode.signIn)
                Align(
                  alignment: Alignment.centerRight,
                  child: _ModeLink(
                    label: 'esqueci a senha',
                    onTap: login.isLoading
                        ? null
                        : () => login.startEmail(EmailAuthMode.resetPassword),
                  ),
                ),
              if (login.error case final error?) ...[
                const SizedBox(height: 14),
                NoticeCard(message: error, highlighted: true),
              ],
              if (login.notice case final notice?) ...[
                const SizedBox(height: 14),
                NoticeCard(message: notice),
              ],
              const SizedBox(height: 20),
              AuthSubmitButton(
                label: submitLabel,
                isLoading: login.isLoading,
                onTap: login.canSubmit ? login.submitEmail : null,
              ),
              const SizedBox(height: 16),
              Center(
                child: switch (login.mode) {
                  EmailAuthMode.signIn => _ModeLink(
                    label: 'não tem conta? criar conta',
                    onTap: login.isLoading
                        ? null
                        : () => login.startEmail(EmailAuthMode.signUp),
                  ),
                  EmailAuthMode.signUp => _ModeLink(
                    label: 'já tem conta? entrar',
                    onTap: login.isLoading
                        ? null
                        : () => login.startEmail(EmailAuthMode.signIn),
                  ),
                  EmailAuthMode.resetPassword => _ModeLink(
                    label: 'lembrou? entrar',
                    onTap: login.isLoading
                        ? null
                        : () => login.startEmail(EmailAuthMode.signIn),
                  ),
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Link sublinhado que troca o modo do formulário
class _ModeLink extends StatelessWidget {
  const _ModeLink({required this.label, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onTap,
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 14,
          color: AppColors.inkSoft,
          decoration: TextDecoration.underline,
        ),
      ),
    );
  }
}
