import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_theme.dart';
import '../../domain/models/command_entry.dart';
import '../../domain/models/greenhouse_command.dart';
import '../../domain/models/greenhouse_mode.dart';
import '../core/widgets/ink_switch.dart';
import '../core/widgets/page_header.dart';
import '../core/widgets/paper_card.dart';
import '../core/widgets/pill.dart';
import '../core/widgets/section_label.dart';
import '../greenhouse/dashboard_view_model.dart';
import 'controls_view_model.dart';

class ControlsView extends StatelessWidget {
  const ControlsView({super.key});

  @override
  Widget build(BuildContext context) {
    final dashboard = context.watch<DashboardViewModel>();
    final controls = context.watch<ControlsViewModel>();

    final reading = dashboard.reading;
    // Firmware inicia em AUTO; sem leitura ainda, assume AUTO.
    final isAuto = reading?.mode != GreenhouseMode.manual;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          const PageHeader(title: 'Controles', subtitle: 'Comandos para o ESP32'),
          const SizedBox(height: 16),
          if (dashboard.isOffline) ...[
            const _OfflineWarning(),
            const SizedBox(height: 16),
          ],
          if (controls.lastError != null) ...[
            _ErrorCard(message: controls.lastError!),
            const SizedBox(height: 16),
          ],
          _ModeSelector(isAuto: isAuto, onSelect: controls.send),
          const SizedBox(height: 16),
          PaperCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              children: [
                _ControlSwitch(
                  label: "Bomba d'água",
                  value: reading?.isPumpOn ?? false,
                  enabled: !isAuto,
                  onChanged: (v) => controls.send(
                    v ? GreenhouseCommand.pumpOn : GreenhouseCommand.pumpOff,
                  ),
                ),
                const _Divider(),
                _ControlSwitch(
                  label: 'Ventilação',
                  subtitle: 'cooler + janela',
                  value: reading?.isCoolerOn ?? false,
                  enabled: !isAuto,
                  onChanged: (v) => controls.send(
                    v
                        ? GreenhouseCommand.ventilationOn
                        : GreenhouseCommand.ventilationOff,
                  ),
                ),
                const _Divider(),
                _ControlSwitch(
                  label: 'Segurança',
                  subtitle: 'máx. 15 s · descanso 60 s',
                  value: reading?.isSafetyOn ?? true,
                  enabled: true,
                  onChanged: (v) => controls.send(
                    v ? GreenhouseCommand.safetyOn : GreenhouseCommand.safetyOff,
                  ),
                ),
                const _Divider(),
                _WindowSlider(
                  angle: reading?.windowAngle,
                  enabled: !isAuto,
                  onSendAngle: controls.sendWindow,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _StatusButton(
            isSending: controls.isSending,
            onTap: () => controls.send(GreenhouseCommand.status),
          ),
          const SizedBox(height: 20),
          _CommandQueue(commands: controls.commands),
        ],
      ),
    );
  }
}

class _ModeSelector extends StatelessWidget {
  const _ModeSelector({required this.isAuto, required this.onSelect});

  final bool isAuto;
  final void Function(GreenhouseCommand) onSelect;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Pill(
                label: 'AUTO',
                selected: isAuto,
                color: AppColors.green,
                onTap: () => onSelect(GreenhouseCommand.auto),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Pill(
                label: 'MANUAL',
                selected: !isAuto,
                color: AppColors.green,
                onTap: () => onSelect(GreenhouseCommand.manual),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          isAuto
              ? 'A estufa liga e desliga bomba, cooler e janela sozinha.'
              : 'Você controla bomba, cooler e janela por aqui.',
          style: AppTextStyles.handwritten(fontSize: 18),
        ),
      ],
    );
  }
}

class _ControlSwitch extends StatelessWidget {
  const _ControlSwitch({
    required this.label,
    required this.value,
    required this.enabled,
    required this.onChanged,
    this.subtitle,
  });

  final String label;
  final bool value;
  final bool enabled;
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
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        label,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    if (!enabled) ...[
                      const SizedBox(width: 8),
                      const Text(
                        'bloqueado no AUTO',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.pink,
                        ),
                      ),
                    ],
                  ],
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
          InkSwitch(value: value, onChanged: enabled ? onChanged : null),
        ],
      ),
    );
  }
}

class _WindowSlider extends StatefulWidget {
  const _WindowSlider({
    required this.angle,
    required this.enabled,
    required this.onSendAngle,
  });

  final int? angle;
  final bool enabled;
  final ValueChanged<int> onSendAngle;

  @override
  State<_WindowSlider> createState() => _WindowSliderState();
}

class _WindowSliderState extends State<_WindowSlider> {
  static const _maxAngle = 180.0;

  double _percent = 0;
  bool _dragging = false;

  @override
  void initState() {
    super.initState();
    _syncFromAngle();
  }

  @override
  void didUpdateWidget(covariant _WindowSlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_dragging) _syncFromAngle();
  }

  void _syncFromAngle() {
    final angle = widget.angle;
    if (angle != null) _percent = angle / _maxAngle * 100;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Janela',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              if (!widget.enabled) ...[
                const SizedBox(width: 8),
                const Text(
                  'bloqueado no AUTO',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.pink,
                  ),
                ),
              ],
              const Spacer(),
              Text(
                '${_percent.round()}%',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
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
              value: _percent.clamp(0, 100),
              min: 0,
              max: 100,
              onChanged: widget.enabled
                  ? (v) => setState(() {
                      _percent = v;
                      _dragging = true;
                    })
                  : null,
              onChangeEnd: widget.enabled
                  ? (v) {
                      setState(() => _dragging = false);
                      widget.onSendAngle((v * _maxAngle / 100).round());
                    }
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusButton extends StatelessWidget {
  const _StatusButton({required this.onTap, required this.isSending});

  final VoidCallback onTap;
  final bool isSending;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.ink,
      borderRadius: BorderRadius.circular(99),
      child: InkWell(
        onTap: isSending ? null : onTap,
        borderRadius: BorderRadius.circular(99),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Center(
            child: isSending
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.card,
                    ),
                  )
                : const Text(
                    'STATUS',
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

class _CommandQueue extends StatelessWidget {
  const _CommandQueue({required this.commands});

  final List<CommandEntry> commands;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionLabel('Fila de comandos'),
        const SizedBox(height: 8),
        if (commands.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              'Nenhum comando enviado ainda.',
              style: AppTextStyles.handwritten(),
            ),
          )
        else
          for (final command in commands) _CommandQueueItem(entry: command),
      ],
    );
  }
}

class _CommandQueueItem extends StatelessWidget {
  const _CommandQueueItem({required this.entry});

  final CommandEntry entry;

  @override
  Widget build(BuildContext context) {
    final statusColor = entry.isExecuted ? AppColors.green : AppColors.pink;
    final statusLabel = entry.isExecuted ? 'executado' : 'pendente';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              entry.command,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: statusColor,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              statusLabel,
              style: const TextStyle(
                color: AppColors.card,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OfflineWarning extends StatelessWidget {
  const _OfflineWarning();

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
          const Icon(Icons.wifi_off_rounded, color: AppColors.pink),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Comandos enviados agora ficam na fila até a estufa voltar.',
              style: AppTextStyles.handwritten(fontSize: 17),
            ),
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
