import 'package:flutter/material.dart';

import '../../core/config/app_theme.dart';

/// Campo dos formulários de login, com rótulo e dica acima.
class AuthField extends StatelessWidget {
  const AuthField({
    super.key,
    required this.label,
    required this.onChanged,
    this.hint,
    this.initialValue,
    this.keyboardType,
    this.autofillHints,
    this.textInputAction,
    this.obscureText = false,
    this.onSubmitted,
    this.trailing,
  });

  final String label;
  final String? hint;
  final String? initialValue;
  final TextInputType? keyboardType;
  final Iterable<String>? autofillHints;
  final TextInputAction? textInputAction;
  final bool obscureText;
  final ValueChanged<String> onChanged;
  final ValueChanged<String>? onSubmitted;
  final Widget? trailing;

  static const _border = OutlineInputBorder(
    borderRadius: BorderRadius.all(Radius.circular(12)),
    borderSide: BorderSide(color: AppColors.ink, width: 1.5),
  );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(label, style: AppTextStyles.label())),
            if (hint != null) Text(hint!, style: AppTextStyles.label()),
          ],
        ),
        const SizedBox(height: 6),
        TextFormField(
          initialValue: initialValue,
          keyboardType: keyboardType,
          autofillHints: autofillHints,
          textInputAction: textInputAction,
          obscureText: obscureText,
          autocorrect: false,
          enableSuggestions: !obscureText,
          onChanged: onChanged,
          onFieldSubmitted: onSubmitted,
          style: const TextStyle(fontSize: 16, color: AppColors.ink),
          decoration: InputDecoration(
            filled: true,
            fillColor: AppColors.note,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),
            border: _border,
            enabledBorder: _border,
            focusedBorder: _border.copyWith(
              borderSide: const BorderSide(color: AppColors.pink, width: 2),
            ),
            suffixIcon: trailing,
          ),
        ),
      ],
    );
  }
}

// Botão rosa com sombra de tinta, como o "ENTRAR" do protótipo
class AuthSubmitButton extends StatelessWidget {
  const AuthSubmitButton({
    super.key,
    required this.label,
    required this.isLoading,
    required this.onTap,
  });

  final String label;
  final bool isLoading;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: onTap == null && !isLoading ? 0.45 : 1,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          borderRadius: BorderRadius.all(Radius.circular(99)),
          boxShadow: [BoxShadow(color: AppColors.ink, offset: Offset(3, 3))],
        ),
        child: Material(
          color: AppColors.pink,
          shape: const StadiumBorder(
            side: BorderSide(color: AppColors.ink, width: 2),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              height: 52,
              child: Center(
                child: isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.ink,
                        ),
                      )
                    : Text(
                        label,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 2,
                          color: AppColors.ink,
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
