import 'package:flutter/material.dart';

import '../../../core/config/app_theme.dart';

// Linha de cartão com nome, legenda e um controle à direita (interruptor, botão)
class CardRow extends StatelessWidget {
  const CardRow({
    super.key,
    required this.name,
    required this.trailing,
    this.subtitle,
    this.dimmed = false,
    this.showDivider = true,
    this.below,
  });

  final String name;
  final String? subtitle;
  final Widget trailing;

  // Esmaece o texto quando o controle está bloqueado
  final bool dimmed;
  final bool showDivider;

  // Conteúdo extra embaixo da linha (ex.: slider)
  final Widget? below;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        border: showDivider
            ? const Border(bottom: BorderSide(color: AppColors.rowDivider))
            : null,
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Opacity(
                  opacity: dimmed ? 0.45 : 1,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              trailing,
            ],
          ),
          ?below,
        ],
      ),
    );
  }
}
