import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_theme.dart';
import '../../domain/models/command_entry.dart';
import '../../domain/models/greenhouse_command.dart';
import '../../domain/models/greenhouse_mode.dart';
import '../core/widgets/card_row.dart';
import '../core/widgets/dashed.dart';
import '../core/widgets/ink_switch.dart';
import '../core/widgets/notice_card.dart';
import '../core/widgets/outline_button.dart';
import '../core/widgets/page_header.dart';
import '../core/widgets/paper_card.dart';
import '../core/widgets/section_label.dart';
import '../greenhouse/dashboard_view_model.dart';
import '../voice/voice_command_view.dart';
import 'controls_view_model.dart';
import 'window_position.dart';

double _radians(double degrees) => degrees * math.pi / 180;

class ControlsView extends StatelessWidget {
  const ControlsView({super.key});

  @override
  Widget build(BuildContext context) {
    final dashboard = context.watch<DashboardViewModel>();
    final controls = context.watch<ControlsViewModel>();

    final reading = dashboard.reading;
    // Firmware inicia em AUTO; sem leitura ainda, assume AUTO
    final isAuto = reading?.mode != GreenhouseMode.manual;
    final isEco = reading?.ecoMode ?? false;
    final isSafetyOn = reading?.isSafetyOn ?? true;

    // O ESP ignora bomba/ventilação/janela no AUTO e abrir a janela no ECO
    final manualBlock = isAuto ? 'bloqueado no AUTO' : null;
    final ventilationBlock = manualBlock ?? (isEco ? 'bloqueado no ECO' : null);

    final isPumpOn = reading?.isPumpOn ?? false;
    final isCoolerOn = reading?.isCoolerOn ?? false;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Expanded(
                child: PageHeader(
                  title: 'Controles',
                  subtitle: 'Comandos para o ESP32',
                ),
              ),
              _VoiceButton(
                onTap: () =>
                    Navigator.of(context).push(VoiceCommandView.route()),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (dashboard.isOffline) ...[
            Transform.rotate(
              angle: _radians(-1.5),
              child: Text(
                'sem sinal da estufa: comandos enviados agora ficam na fila '
                'até ela voltar.',
                style: AppTextStyles.handwritten().copyWith(
                  color: AppColors.pink,
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],
          if (controls.lastError case final error?) ...[
            NoticeCard(message: error, highlighted: true),
            const SizedBox(height: 14),
          ],
          _ModeSelector(isAuto: isAuto, onSelect: controls.send),
          const SizedBox(height: 14),
          Transform.rotate(
            angle: _radians(-1.5),
            child: Text(
              isAuto
                  ? 'a estufa decide sozinha. troque para manual para ligar '
                        'bomba e ventilação.'
                  : 'você no comando — a automação por solo e temperatura '
                        'fica pausada.',
              style: AppTextStyles.handwritten(),
            ),
          ),
          const SizedBox(height: 14),
          PaperCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                CardRow(
                  name: "Bomba d'água",
                  subtitle:
                      manualBlock ??
                      switch ((isPumpOn, isSafetyOn)) {
                        (true, true) => 'ligada · desliga em 15 s',
                        (true, false) => 'ligada',
                        (false, _) => 'desligada',
                      },
                  dimmed: manualBlock != null,
                  trailing: InkSwitch(
                    value: isPumpOn,
                    onChanged: manualBlock != null
                        ? null
                        : (on) => controls.send(
                            on
                                ? GreenhouseCommand.pumpOn
                                : GreenhouseCommand.pumpOff,
                          ),
                  ),
                ),
                CardRow(
                  name: 'Ventilação',
                  subtitle:
                      ventilationBlock ??
                      (isCoolerOn
                          ? 'cooler ligado · janela aberta'
                          : 'cooler + janela juntos'),
                  dimmed: ventilationBlock != null,
                  trailing: InkSwitch(
                    value: isCoolerOn,
                    onChanged: ventilationBlock != null
                        ? null
                        : (on) => controls.send(
                            on
                                ? GreenhouseCommand.ventilationOn
                                : GreenhouseCommand.ventilationOff,
                          ),
                  ),
                ),
                _WindowRow(
                  angle: reading?.windowAngle,
                  blockReason: ventilationBlock,
                  onSend: controls.sendWindow,
                ),
                CardRow(
                  name: 'Segurança',
                  subtitle: 'máx. 15 s · descanso 60 s',
                  showDivider: false,
                  trailing: InkSwitch(
                    value: isSafetyOn,
                    onChanged: (on) => controls.send(
                      on
                          ? GreenhouseCommand.safetyOn
                          : GreenhouseCommand.safetyOff,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const Expanded(child: SectionLabel('Fila de comandos')),
              InkOutlineButton(
                label: 'STATUS',
                onTap: () => controls.send(GreenhouseCommand.status),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _CommandQueue(commands: controls.commands),
        ],
      ),
    );
  }
}

// Abre a tela de comando por voz
class _VoiceButton extends StatelessWidget {
  const _VoiceButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Comando por voz',
      child: Material(
        color: AppColors.pink,
        shape: const CircleBorder(
          side: BorderSide(color: AppColors.ink, width: 2),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: const SizedBox(
            width: 52,
            height: 52,
            child: Icon(Icons.mic, color: AppColors.card, size: 26),
          ),
        ),
      ),
    );
  }
}

// Seletor AUTO | MANUAL em pílula única com borda de tinta
class _ModeSelector extends StatelessWidget {
  const _ModeSelector({required this.isAuto, required this.onSelect});

  final bool isAuto;
  final ValueChanged<GreenhouseCommand> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: AppColors.ink, width: 2),
      ),
      child: Row(
        children: [
          Expanded(
            child: _ModeOption(
              label: 'AUTO',
              selected: isAuto,
              onTap: () => onSelect(GreenhouseCommand.auto),
            ),
          ),
          Expanded(
            child: _ModeOption(
              label: 'MANUAL',
              selected: !isAuto,
              onTap: () => onSelect(GreenhouseCommand.manual),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeOption extends StatelessWidget {
  const _ModeOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.ink : Colors.transparent,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          // Reenviar o modo atual só lotaria a fila
          onTap: selected ? null : onTap,
          child: SizedBox(
            height: 42,
            child: Center(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.5,
                  color: selected ? AppColors.card : AppColors.ink,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WindowRow extends StatefulWidget {
  const _WindowRow({
    required this.angle,
    required this.blockReason,
    required this.onSend,
  });

  final int? angle;
  final String? blockReason;
  final ValueChanged<int> onSend;

  @override
  State<_WindowRow> createState() => _WindowRowState();
}

class _WindowRowState extends State<_WindowRow> {
  double _percent = 0;
  bool _dragging = false;
  PendingWindowAngle? _pending;

  @override
  void initState() {
    super.initState();
    _syncFromReading();
  }

  @override
  void didUpdateWidget(covariant _WindowRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncFromReading();
  }

  void _syncFromReading() {
    final angle = widget.angle;
    if (_dragging || angle == null) return;

    // Segura o alvo enviado até a leitura confirmar, senão o slider volta
    final pending = _pending;
    if (pending != null) {
      if (!pending.isSettled(angle, DateTime.now())) return;
      _pending = null;
    }
    _percent = angleToPercent(angle);
  }

  void _send(double percent) {
    final angle = percentToAngle(percent);
    setState(() {
      _dragging = false;
      _pending = PendingWindowAngle(angle, DateTime.now());
    });
    widget.onSend(angle);
  }

  @override
  Widget build(BuildContext context) {
    final blocked = widget.blockReason != null;

    return CardRow(
      name: 'Janela',
      subtitle:
          widget.blockReason ??
          (_pending != null ? 'enviando posição…' : 'abertura do servo'),
      dimmed: blocked,
      trailing: Text(
        '${_percent.round()}%',
        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
      ),
      below: SliderTheme(
        data: SliderTheme.of(context).copyWith(
          activeTrackColor: AppColors.green,
          inactiveTrackColor: AppColors.switchOff,
          thumbColor: AppColors.pink,
          trackHeight: 6,
        ),
        child: Slider(
          value: _percent.clamp(0, 100),
          max: 100,
          onChanged: blocked
              ? null
              : (value) => setState(() {
                  _percent = value;
                  _dragging = true;
                }),
          // Envia só ao soltar, para não lotar a tabela comandos
          onChangeEnd: blocked ? null : _send,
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
    return DashedBox(
      child: commands.isEmpty
          ? const Text(
              '› nenhum comando ainda',
              style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
            )
          : Column(
              children: [
                for (final (index, entry) in commands.indexed)
                  Padding(
                    padding: EdgeInsets.only(top: index == 0 ? 0 : 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '› ${entry.command}',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          entry.isExecuted ? 'executado' : 'pendente',
                          style: TextStyle(
                            fontSize: 14,
                            color: entry.isExecuted
                                ? AppColors.green
                                : AppColors.pink,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}
