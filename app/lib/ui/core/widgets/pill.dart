import 'package:flutter/material.dart';

import '../../../core/config/app_theme.dart';

// Pílula com borda: selecionável (filtros) ou só informativa (ex.: "MODO AUTO")
class Pill extends StatelessWidget {
  const Pill({
    super.key,
    required this.label,
    this.selected = false,
    this.onTap,
    this.color = AppColors.ink,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.pink : Colors.transparent,
      shape: StadiumBorder(side: BorderSide(color: color, width: 1.5)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Text(
            label.toUpperCase(),
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
              color: selected ? AppColors.ink : color,
            ),
          ),
        ),
      ),
    );
  }
}
