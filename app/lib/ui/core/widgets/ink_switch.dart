import 'package:flutter/material.dart';

import '../../../core/config/app_theme.dart';

// Interruptor com borda preta; onChanged nulo deixa desabilitado
class InkSwitch extends StatelessWidget {
  const InkSwitch({super.key, required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool>? onChanged;

  static const _duration = Duration(milliseconds: 180);

  @override
  Widget build(BuildContext context) {
    final enabled = onChanged != null;

    return Semantics(
      toggled: value,
      enabled: enabled,
      child: GestureDetector(
        onTap: enabled ? () => onChanged!(!value) : null,
        child: Opacity(
          opacity: enabled ? 1 : 0.45,
          child: AnimatedContainer(
            duration: _duration,
            width: 56,
            height: 32,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: value ? AppColors.pink : AppColors.switchOff,
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: AppColors.ink, width: 2),
            ),
            child: AnimatedAlign(
              duration: _duration,
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: AppColors.card,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.ink, width: 2),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
