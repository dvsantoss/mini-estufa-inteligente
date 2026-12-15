import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_theme.dart';
import '../../domain/models/config.dart';
import '../../domain/models/greenhouse_command.dart';
import '../../domain/models/growth_profile.dart';
import '../auth/session_view_model.dart';
import '../controls/controls_view_model.dart';
import '../core/format.dart';
import '../core/widgets/card_row.dart';
import '../core/widgets/dashed.dart';
import '../core/widgets/ink_switch.dart';
import '../core/widgets/notice_card.dart';
import '../core/widgets/outline_button.dart';
import '../core/widgets/page_header.dart';
import '../core/widgets/paper_card.dart';
import '../core/widgets/pill.dart';
import '../core/widgets/section_label.dart';
import '../greenhouse/dashboard_view_model.dart';
import 'config_view_model.dart';

double _radians(double degrees) => degrees * math.pi / 180;

class SettingsView extends StatelessWidget {
  const SettingsView({super.key});

  // O enunciado pede que aplicar o perfil coloque a estufa no automático
  static Future<void> _saveAndApply(
    ConfigViewModel config,
    ControlsViewModel controls,
  ) async {
    if (await config.save()) await controls.send(GreenhouseCommand.auto);
  }

  @override
  Widget build(BuildContext context) {
    final dashboard = context.watch<DashboardViewModel>();
    final controls = context.watch<ControlsViewModel>();
    final config = context.watch<ConfigViewModel>();
    final session = context.watch<SessionViewModel>();
    final reading = dashboard.reading;

    final error = controls.lastError ?? config.lastError ?? session.lastError;
    final isEco = reading?.ecoMode ?? false;
    final isMaxVentilation = reading?.maxVentilation ?? false;
    final isIrrigating = reading?.quickIrrigation ?? false;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          const PageHeader(title: 'Ajustes', subtitle: 'Ficha da estufa'),
          const SizedBox(height: 14),
          if (error != null) ...[
            NoticeCard(message: error, highlighted: true),
            const SizedBox(height: 14),
          ],
          const SectionLabel('Limites da automação'),
          const SizedBox(height: 14),
          _Limits(
            config: config,
            onSave: () => _saveAndApply(config, controls),
          ),
          const SizedBox(height: 20),
          const SectionLabel('Funções especiais'),
          const SizedBox(height: 14),
          PaperCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                CardRow(
                  name: 'Ventilação máxima',
                  // O ESP recusa VENTMAX ON com ECO ligado
                  subtitle: isEco && !isMaxVentilation
                      ? 'bloqueado no ECO'
                      : 'cooler + janela a 180°',
                  dimmed: isEco && !isMaxVentilation,
                  trailing: InkSwitch(
                    value: isMaxVentilation,
                    onChanged: isEco && !isMaxVentilation
                        ? null
                        : (on) => controls.send(
                            on
                                ? GreenhouseCommand.ventMaxOn
                                : GreenhouseCommand.ventMaxOff,
                          ),
                  ),
                ),
                CardRow(
                  name: 'Modo econômico',
                  subtitle:
                      'envia a cada 30 s e suspende irrigação não crítica',
                  trailing: InkSwitch(
                    value: isEco,
                    onChanged: (on) => controls.send(
                      on ? GreenhouseCommand.ecoOn : GreenhouseCommand.ecoOff,
                    ),
                  ),
                ),
                CardRow(
                  name: 'Irrigação rápida',
                  subtitle: 'pulso de 3 s · respeita o descanso da bomba',
                  showDivider: false,
                  trailing: InkOutlineButton(
                    label: isIrrigating ? 'IRRIGANDO' : 'IRRIGAR',
                    onTap: isIrrigating
                        ? null
                        : () => controls.send(GreenhouseCommand.irrigate),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionLabel('Conexão'),
          const SizedBox(height: 14),
          PaperCard(
            child: Column(
              children: [
                _InfoRow(
                  label: 'Supabase',
                  value: dashboard.error == null ? 'conectado' : 'sem conexão',
                  valueColor: dashboard.error == null
                      ? AppColors.green
                      : AppColors.pink,
                ),
                const DottedDivider(),
                _InfoRow(
                  label: 'Estufa',
                  value: switch ((reading, dashboard.isOffline)) {
                    (null, _) => 'sem leituras',
                    (_, true) => 'sem sinal',
                    (_, false) => 'online',
                  },
                  valueColor: reading == null
                      ? AppColors.textSecondary
                      : dashboard.isOffline
                      ? AppColors.pink
                      : AppColors.green,
                ),
                const DottedDivider(),
                _InfoRow(
                  label: 'Leitura a cada',
                  value: '${dashboard.sendInterval.inSeconds} s',
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionLabel('Conta'),
          const SizedBox(height: 14),
          _Account(session: session),
        ],
      ),
    );
  }
}

class _Account extends StatelessWidget {
  const _Account({required this.session});

  final SessionViewModel session;

  @override
  Widget build(BuildContext context) {
    return PaperCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Logado como', style: TextStyle(fontSize: 15)),
                const SizedBox(height: 2),
                Text(
                  session.user?.email ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          InkOutlineButton(
            label: session.isSigningOut ? 'SAINDO…' : 'SAIR',
            onTap: session.isSigningOut ? null : session.signOut,
          ),
        ],
      ),
    );
  }
}

class _Limits extends StatelessWidget {
  const _Limits({required this.config, required this.onSave});

  final ConfigViewModel config;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    if (config.isLoading) {
      return Text('carregando limites…', style: AppTextStyles.handwritten());
    }

    if (config.error case final error?) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          NoticeCard(message: error, highlighted: true),
          const SizedBox(height: 14),
          InkOutlineButton(label: 'TENTAR DE NOVO', onTap: config.load),
        ],
      );
    }

    final draft = Config(
      soilMoistureMin: config.soilMoistureMin,
      temperatureMax: config.temperatureMax,
      profile: config.profile,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final preset in GrowthProfile.values)
              Pill(
                label: preset.label,
                selected: config.profile == preset.label,
                onTap: () => config.selectProfile(preset),
              ),
            Pill(
              label: 'Personalizado',
              selected: GrowthProfile.fromLabel(config.profile) == null,
              onTap: config.markCustom,
            ),
          ],
        ),
        const SizedBox(height: 14),
        PaperCard(
          child: Column(
            children: [
              _InfoRow(
                label: 'Irrigar abaixo de',
                value: '${draft.soilMoistureMin}%',
              ),
              const DottedDivider(),
              _InfoRow(
                label: 'Parar irrigação em',
                value: '${draft.soilMoistureMax}%',
              ),
              const DottedDivider(),
              _InfoRow(
                label: 'Ventilar acima de',
                value: '${formatDecimal(draft.temperatureMax)} °C',
              ),
              const DottedDivider(),
              _InfoRow(
                label: 'Parar ventilação em',
                value: '${formatDecimal(draft.temperatureMin)} °C',
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        PaperCard(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Column(
            children: [
              // Faixas iguais às do check da tabela config e do firmware
              _LimitSlider(
                label: 'Irrigar abaixo de',
                display: '${draft.soilMoistureMin}%',
                min: 10,
                max: 70,
                divisions: 60,
                value: draft.soilMoistureMin.toDouble(),
                onChanged: config.setSoilMoistureMin,
              ),
              _LimitSlider(
                label: 'Ventilar acima de',
                display: '${formatDecimal(draft.temperatureMax)} °C',
                min: 15,
                max: 40,
                divisions: (25 / ConfigViewModel.temperatureStep).round(),
                value: draft.temperatureMax,
                onChanged: config.setTemperatureMax,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Transform.rotate(
          angle: _radians(-1),
          child: Text(
            config.hasChanges
                ? 'não salvo. salvar grava os limites e coloca a estufa '
                      'no automático.'
                : 'em uso na estufa: ${config.saved.profile.toLowerCase()}.',
            style: AppTextStyles.handwritten(fontSize: 19),
          ),
        ),
        const SizedBox(height: 14),
        _SaveButton(isSaving: config.isSaving, onTap: onSave),
      ],
    );
  }
}

// Linha "rótulo ........ valor" dos cartões de ficha
class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
    this.valueColor = AppColors.ink,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Row(
        children: [
          Expanded(child: Text(label, style: const TextStyle(fontSize: 15))),
          Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: valueColor,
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
    required this.display,
    required this.min,
    required this.max,
    required this.divisions,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final String display;
  final double min;
  final double max;
  final int divisions;
  final double value;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(display, style: const TextStyle(fontSize: 15)),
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
            divisions: divisions,
            label: display,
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
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: isSaving ? null : onTap,
        child: SizedBox(
          height: 48,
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
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.5,
                      color: AppColors.card,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
