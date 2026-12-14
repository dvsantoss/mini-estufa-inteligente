import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_theme.dart';
import '../../domain/models/greenhouse_command.dart';
import '../controls/controls_view_model.dart';
import '../core/widgets/ink_switch.dart';
import '../core/widgets/page_header.dart';
import '../core/widgets/paper_card.dart';
import '../core/widgets/pill.dart';
import '../core/widgets/section_label.dart';
import '../greenhouse/dashboard_view_model.dart';

class SettingsView extends StatelessWidget {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    final dashboard = context.watch<DashboardViewModel>();
    final controls = context.watch<ControlsViewModel>();
    final reading = dashboard.reading;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          const PageHeader(title: 'Ajustes', subtitle: 'Ficha da estufa'),
          const SizedBox(height: 16),
          if (controls.lastError != null) ...[
            _ErrorCard(message: controls.lastError!),
            const SizedBox(height: 16),
          ],
          const SectionLabel('Funções especiais'),
          const SizedBox(height: 8),
          PaperCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              children: [
                _SpecialToggle(
                  label: 'Ventilação máxima',
                  subtitle: 'cooler + janela a 180°',
                  value: reading?.maxVentilation ?? false,
                  onChanged: (v) => controls.send(
                    v
                        ? GreenhouseCommand.ventMaxOn
                        : GreenhouseCommand.ventMaxOff,
                  ),
                ),
                const _Divider(),
                _SpecialToggle(
                  label: 'Modo econômico',
                  subtitle: 'envia menos e suspende irrigação não crítica',
                  value: reading?.ecoMode ?? false,
                  onChanged: (v) => controls.send(
                    v ? GreenhouseCommand.ecoOn : GreenhouseCommand.ecoOff,
                  ),
                ),
                const _Divider(),
                _SpecialAction(
                  label: 'Irrigação rápida',
                  subtitle: 'pulso curto de 3 s',
                  active: reading?.quickIrrigation ?? false,
                  onTap: () => controls.send(GreenhouseCommand.irrigate),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SpecialToggle extends StatelessWidget {
  const _SpecialToggle({
    required this.label,
    required this.value,
    required this.onChanged,
    this.subtitle,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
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
          InkSwitch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}

class _SpecialAction extends StatelessWidget {
  const _SpecialAction({
    required this.label,
    required this.active,
    required this.onTap,
    this.subtitle,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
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
          Pill(
            label: active ? 'ativando' : 'IRRIGAR',
            selected: active,
            color: AppColors.green,
            onTap: active ? null : onTap,
          ),
        ],
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.pink, width: 1.5),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, color: AppColors.pink),
          const SizedBox(width: 12),
          Expanded(
            child: Text(message, style: AppTextStyles.handwritten(fontSize: 17)),
          ),
        ],
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) {
    return const Divider(height: 1, thickness: 1.5, color: AppColors.border);
  }
}
