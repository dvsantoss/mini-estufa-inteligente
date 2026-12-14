import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_theme.dart';
import '../../domain/models/config.dart';
import '../../domain/models/greenhouse_command.dart';
import '../../domain/models/growth_profile.dart';
import '../controls/controls_view_model.dart';
import '../core/widgets/ink_switch.dart';
import '../core/widgets/page_header.dart';
import '../core/widgets/paper_card.dart';
import '../core/widgets/pill.dart';
import '../core/widgets/section_label.dart';
import '../greenhouse/dashboard_view_model.dart';
import 'config_view_model.dart';

class SettingsView extends StatelessWidget {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    final dashboard = context.watch<DashboardViewModel>();
    final controls = context.watch<ControlsViewModel>();
    final config = context.watch<ConfigViewModel>();
    final reading = dashboard.reading;

    final error = controls.lastError ?? config.lastError;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          const PageHeader(title: 'Ajustes', subtitle: 'Ficha da estufa'),
          const SizedBox(height: 16),
          if (error != null) ...[
            _ErrorCard(message: error),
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
          const SizedBox(height: 20),
          const SectionLabel('Limites da automação'),
          const SizedBox(height: 8),
          _LimitsCard(
            config: config,
            onSave: () async {
              await config.save();
              controls.send(GreenhouseCommand.auto);
            },
          ),
          const SizedBox(height: 20),
          const SectionLabel('Conexão'),
          const SizedBox(height: 8),
          _ConnectionCard(offline: dashboard.isOffline),
        ],
      ),
    );
  }
}

class _LimitsCard extends StatelessWidget {
  const _LimitsCard({required this.config, required this.onSave});

  final ConfigViewModel config;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    if (config.isLoading) {
      return const PaperCard(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (config.error != null) {
      return PaperCard(
        padding: const EdgeInsets.all(16),
        child: Text(
          config.error!,
          style: AppTextStyles.handwritten(fontSize: 17),
        ),
      );
    }

    return PaperCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final preset in GrowthProfile.values)
                Pill(
                  label: preset.label,
                  selected: config.profile == preset.label,
                  color: AppColors.green,
                  onTap: () => config.selectProfile(preset),
                ),
              Pill(
                label: 'Personalizado',
                selected: config.profile == 'Personalizado',
                color: AppColors.green,
                onTap: () => config.markCustom(),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _LimitRow(label: 'Irrigar abaixo de', value: '${config.soilMoistureMin}%'),
          _LimitRow(
            label: 'Parar irrigação em',
            value: '${config.soilMoistureMin + soilHysteresis}%',
          ),
          _LimitRow(
            label: 'Ventilar acima de',
            value: '${_formatTemp(config.temperatureMax)}°C',
          ),
          _LimitRow(
            label: 'Parar ventilação em',
            value: '${_formatTemp(config.temperatureMax - temperatureHysteresis)}°C',
          ),
          const SizedBox(height: 12),
          _LimitSlider(
            label: 'Irrigar abaixo de',
            min: 10,
            max: 70,
            value: config.soilMoistureMin.toDouble(),
            display: '${config.soilMoistureMin}%',
            onChanged: config.setSoilMoistureMin,
          ),
          _LimitSlider(
            label: 'Ventilar acima de',
            min: 15,
            max: 40,
            value: config.temperatureMax,
            display: '${_formatTemp(config.temperatureMax)}°C',
            onChanged: config.setTemperatureMax,
          ),
          const SizedBox(height: 12),
          _SaveButton(isSaving: config.isSaving, onTap: onSave),
        ],
      ),
    );
  }

  static String _formatTemp(double value) => value == value.roundToDouble()
      ? value.round().toString()
      : value.toStringAsFixed(1).replaceAll('.', ',');
}

class _LimitRow extends StatelessWidget {
  const _LimitRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: AppTextStyles.handwritten(fontSize: 19),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _LimitSlider extends StatelessWidget {
  const _LimitSlider({
    required this.label,
    required this.min,
    required this.max,
    required this.value,
    required this.display,
    required this.onChanged,
  });

  final String label;
  final double min;
  final double max;
  final double value;
  final String display;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
            ),
            Text(
              display,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.green,
              ),
            ),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: AppColors.green,
            inactiveTrackColor: AppColors.switchOff,
            thumbColor: AppColors.pink,
            trackHeight: 6,
          ),
          child: Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}

class _SaveButton extends StatelessWidget {
  const _SaveButton({required this.isSaving, required this.onTap});

  final bool isSaving;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.ink,
      borderRadius: BorderRadius.circular(99),
      child: InkWell(
        onTap: isSaving ? null : onTap,
        borderRadius: BorderRadius.circular(99),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Center(
            child: isSaving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.card,
                    ),
                  )
                : const Text(
                    'SALVAR',
                    style: TextStyle(
                      color: AppColors.card,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 2,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _ConnectionCard extends StatelessWidget {
  const _ConnectionCard({required this.offline});

  final bool offline;

  @override
  Widget build(BuildContext context) {
    return PaperCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        children: [
          _ConnectionRow(
            label: 'Supabase',
            value: 'conectado',
            valueColor: AppColors.green,
          ),
          const _Divider(),
          _ConnectionRow(
            label: 'Estufa',
            value: offline ? 'sem sinal' : 'online',
            valueColor: offline ? AppColors.pink : AppColors.green,
          ),
          const _Divider(),
          _ConnectionRow(
            label: 'Leitura',
            value: 'a cada 10 s',
            valueColor: AppColors.textSecondary,
          ),
        ],
      ),
    );
  }
}

class _ConnectionRow extends StatelessWidget {
  const _ConnectionRow({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: AppTextStyles.handwritten(fontSize: 19),
            ),
          ),
          Container(
            width: 8,
            height: 8,
            margin: const EdgeInsets.only(right: 8),
            decoration: BoxDecoration(color: valueColor, shape: BoxShape.circle),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: valueColor,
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
