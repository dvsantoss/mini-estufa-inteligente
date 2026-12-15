import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_theme.dart';
import '../core/widgets/dotted_paper.dart';
import '../core/widgets/notice_card.dart';
import 'auth_widgets.dart';
import 'login_view_model.dart';
import 'new_password_view_model.dart';
import 'session_view_model.dart';

/// Aberta pelo link de "esqueci a senha": o usuário já está logado e só
/// entra no app depois de criar a senha nova.
class NewPasswordView extends StatelessWidget {
  const NewPasswordView({super.key});

  @override
  Widget build(BuildContext context) {
    final form = context.watch<NewPasswordViewModel>();
    final email = context.select<SessionViewModel, String>(
      (session) => session.user?.email ?? '',
    );

    return Scaffold(
      body: DottedPaper(
        color: AppColors.paper,
        dotColor: AppColors.paperDot,
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(26, 40, 26, 30),
            child: AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'senha\nnova.',
                    style: AppTextStyles.display(fontSize: 46, shadowOffset: 4),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Crie a senha nova para $email.',
                    style: const TextStyle(
                      fontSize: 15,
                      color: AppColors.inkSoft,
                    ),
                  ),
                  const SizedBox(height: 26),
                  AuthField(
                    label: 'SENHA NOVA',
                    hint: 'MÍN. ${LoginViewModel.minPasswordLength} CARACTERES',
                    obscureText: !form.isPasswordVisible,
                    autofillHints: const [AutofillHints.newPassword],
                    textInputAction: TextInputAction.done,
                    onChanged: form.setPassword,
                    onSubmitted: (_) => form.submit(),
                    trailing: TextButton(
                      onPressed: form.togglePasswordVisibility,
                      child: Text(
                        form.isPasswordVisible ? 'OCULTAR' : 'MOSTRAR',
                        style: AppTextStyles.label(color: AppColors.green),
                      ),
                    ),
                  ),
                  if (form.error case final error?) ...[
                    const SizedBox(height: 14),
                    NoticeCard(message: error, highlighted: true),
                  ],
                  const SizedBox(height: 20),
                  AuthSubmitButton(
                    label: 'SALVAR SENHA',
                    isLoading: form.isSaving,
                    onTap: form.canSubmit ? form.submit : null,
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: TextButton(
                      onPressed: form.isSaving || form.isLeaving
                          ? null
                          : form.leave,
                      child: Text(
                        form.isLeaving ? 'saindo…' : 'agora não, sair',
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.inkSoft,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
