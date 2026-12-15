import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_theme.dart';
import '../core/widgets/dotted_paper.dart';
import '../core/widgets/notice_card.dart';
import '../core/widgets/pill.dart';
import '../greenhouse/illustrations.dart';
import 'email_auth_sheet.dart';
import 'greeting.dart';
import 'login_view_model.dart';

double _radians(double degrees) => degrees * math.pi / 180;

/// Tela de login "Ideia C · um toque" (2j do protótipo).
class LoginView extends StatelessWidget {
  const LoginView({super.key});

  static Future<void> _openEmail(BuildContext context, EmailAuthMode mode) {
    final login = context.read<LoginViewModel>()..startEmail(mode);
    return EmailAuthSheet.show(context).whenComplete(login.clearError);
  }

  @override
  Widget build(BuildContext context) {
    final login = context.watch<LoginViewModel>();

    return Scaffold(
      body: DottedPaper(
        color: AppColors.paper,
        dotColor: AppColors.paperDot,
        child: SafeArea(
          // Rola em telas baixas sem perder o espaço flexível da ilustração
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(26, 10, 26, 30),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Image.asset(
                              'assets/images/app_icon.png',
                              height: 34,
                              semanticLabel: 'Ícone da estufa',
                            ),
                            const SizedBox(width: 10),
                            Text(
                              'estufa',
                              style: AppTextStyles.logo(fontSize: 30).copyWith(
                                shadows: const [
                                  Shadow(
                                    offset: Offset(2, 2),
                                    color: AppColors.green,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Align(
                                alignment: Alignment.centerRight,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Pill(
                                    label: 'Diário nº 001',
                                    color: AppColors.green,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 50),
                        Transform.rotate(
                          angle: _radians(-2),
                          alignment: Alignment.centerLeft,
                          child: Text(
                            greetingFor(DateTime.now()),
                            style: AppTextStyles.handwritten(fontSize: 28),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'suas plantas\nsentiram\nsua falta.',
                          style: AppTextStyles.display(
                            fontSize: 46,
                            shadowOffset: 4,
                          ),
                        ),
                        const Expanded(
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: Padding(
                              padding: EdgeInsets.symmetric(vertical: 14),
                              child: FlowerBranchIllustration(),
                            ),
                          ),
                        ),
                        if (login.error case final error?) ...[
                          NoticeCard(message: error, highlighted: true),
                          const SizedBox(height: 14),
                        ],
                        _BigButton(
                          label: 'CONTINUAR COM GOOGLE',
                          filled: true,
                          leading: const _GoogleMark(),
                          onTap: login.isLoading
                              ? null
                              : login.signInWithGoogle,
                        ),
                        const SizedBox(height: 14),
                        _BigButton(
                          label: 'ENTRAR COM E-MAIL',
                          onTap: login.isLoading
                              ? null
                              : () => _openEmail(context, EmailAuthMode.signIn),
                        ),
                        const SizedBox(height: 14),
                        _SignUpLink(
                          onTap: login.isLoading
                              ? null
                              : () => _openEmail(context, EmailAuthMode.signUp),
                        ),
                        const SizedBox(height: 14),
                        Transform.rotate(
                          angle: _radians(-1),
                          child: Text(
                            'sem login, a estufa segue no automático.',
                            textAlign: TextAlign.center,
                            style: AppTextStyles.handwritten(fontSize: 19),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Botão de 54 px: preenchido (tinta) ou contornado
class _BigButton extends StatelessWidget {
  const _BigButton({
    required this.label,
    required this.onTap,
    this.filled = false,
    this.leading,
  });

  final String label;
  final VoidCallback? onTap;
  final bool filled;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final foreground = filled ? AppColors.card : AppColors.ink;

    return Opacity(
      opacity: onTap == null ? 0.45 : 1,
      child: Material(
        color: filled ? AppColors.ink : AppColors.card,
        shape: StadiumBorder(
          side: filled
              ? BorderSide.none
              : const BorderSide(color: AppColors.ink, width: 2),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 54,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (leading != null) ...[leading!, const SizedBox(width: 10)],
                // Encolhe o texto em telas estreitas em vez de estourar
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                        color: foreground,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// "G" em círculo claro, como no protótipo
class _GoogleMark extends StatelessWidget {
  const _GoogleMark();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 26,
      height: 26,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: AppColors.card,
        shape: BoxShape.circle,
      ),
      child: Text(
        'G',
        style: GoogleFonts.archivoBlack(fontSize: 13, color: AppColors.ink),
      ),
    );
  }
}

class _SignUpLink extends StatelessWidget {
  const _SignUpLink({required this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: GestureDetector(
        onTap: onTap,
        child: Text.rich(
          const TextSpan(
            text: 'não tem conta? ',
            children: [
              TextSpan(
                text: 'criar conta',
                style: TextStyle(
                  color: AppColors.pink,
                  fontWeight: FontWeight.w700,
                  decoration: TextDecoration.underline,
                  decorationColor: AppColors.pink,
                ),
              ),
            ],
          ),
          style: const TextStyle(fontSize: 14),
        ),
      ),
    );
  }
}
