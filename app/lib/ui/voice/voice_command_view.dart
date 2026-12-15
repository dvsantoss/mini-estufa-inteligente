import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_theme.dart';
import '../../data/repositories/command_repository.dart';
import '../../data/services/speech_service.dart';
import '../../domain/models/voice_action.dart';
import '../core/widgets/dashed.dart';
import '../core/widgets/dotted_paper.dart';
import '../greenhouse/dashboard_view_model.dart';
import 'voice_command_view_model.dart';
import 'voice_tips.dart';

class VoiceCommandView extends StatelessWidget {
  const VoiceCommandView({super.key});

  // Tela cheia por cima das abas, já ouvindo ao abrir
  static Route<void> route() => MaterialPageRoute(
    fullscreenDialog: true,
    builder: (context) => ChangeNotifierProvider(
      create: (context) => VoiceCommandViewModel(
        context.read<SpeechService>(),
        context.read<CommandRepository>(),
        currentReading: () => context.read<DashboardViewModel>().reading,
      )..listen(),
      child: const VoiceCommandView(),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final voice = context.watch<VoiceCommandViewModel>();

    return Scaffold(
      body: DottedPaper(
        color: AppColors.paper,
        dotColor: AppColors.paperDot,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _TopBar(
                  isListening: voice.isListening,
                  isProcessing: voice.isProcessing,
                ),
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 72),
                        _Transcript(
                          text: voice.recognizedText,
                          isListening: voice.isListening,
                          isProcessing: voice.isProcessing,
                        ),
                        const SizedBox(height: 18),
                        if (_hasResult(voice)) _ResultCard(voice: voice),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Center(
                  child: _MicButton(
                    isListening: voice.isListening,
                    isProcessing: voice.isProcessing,
                    onTap: voice.isSending || voice.isProcessing
                        ? null
                        : (voice.isListening ? voice.stop : voice.listen),
                  ),
                ),
                const SizedBox(height: 28),
                const _TipTicker(),
                const SizedBox(height: 4),
                Center(
                  child: TextButton(
                    onPressed: () => _showAllTips(context),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.pink,
                      minimumSize: Size.zero,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      textStyle: AppTextStyles.label(color: AppColors.pink),
                    ),
                    child: const Text('VER TODAS AS FRASES ›'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static void _showAllTips(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.paper,
    showDragHandle: true,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => const _TipsSheet(),
  );

  static bool _hasResult(VoiceCommandViewModel voice) =>
      voice.plan != null || voice.error != null || voice.isUnrecognized;
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.isListening, required this.isProcessing});

  final bool isListening;
  final bool isProcessing;

  static const _style = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.8,
  );

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            switch ((isListening, isProcessing)) {
              (true, _) => '● OUVINDO',
              (_, true) => '✎ ANOTANDO',
              _ => 'TOQUE PARA FALAR',
            },
            style: _style.copyWith(
              color: switch ((isListening, isProcessing)) {
                (true, _) => AppColors.pink,
                (_, true) => AppColors.green,
                _ => AppColors.textSecondary,
              },
            ),
          ),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          style: TextButton.styleFrom(
            foregroundColor: AppColors.ink,
            textStyle: _style,
          ),
          child: const Text('FECHAR'),
        ),
      ],
    );
  }
}

class _Transcript extends StatelessWidget {
  const _Transcript({
    required this.text,
    required this.isListening,
    required this.isProcessing,
  });

  final String text;
  final bool isListening;
  final bool isProcessing;

  @override
  Widget build(BuildContext context) {
    final isEmpty = text.isEmpty;
    final style = AppTextStyles.handwritten(fontSize: 52).copyWith(
      height: 1,
      color: isEmpty ? AppColors.textSecondary : AppColors.ink,
    );

    return Transform.rotate(
      angle: -3 * math.pi / 180,
      child: isEmpty && isProcessing
          ? _WritingDots(prefix: 'anotando', style: style)
          : Text(
              isEmpty ? (isListening ? 'fale um comando…' : '') : '"$text"',
              style: style,
            ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.voice});

  final VoiceCommandViewModel voice;

  static const _line = TextStyle(fontSize: 16, fontWeight: FontWeight.w700);
  static const _note = TextStyle(fontSize: 13, color: AppColors.inkSoft);

  @override
  Widget build(BuildContext context) {
    final plan = voice.plan;

    return DashedBox(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Text(switch (voice) {
            VoiceCommandViewModel(isSent: true) => 'ENVIADO',
            VoiceCommandViewModel(isSending: true) => 'ENVIANDO…',
            _ => 'VAI ENVIAR',
          }, style: AppTextStyles.label()),
          if (plan != null)
            for (final (index, action) in plan.actions.indexed)
              Text(
                '› ${action.text}',
                // O comando pedido em rosa; a troca de modo em tinta
                style: index == plan.actions.length - 1
                    ? _line.copyWith(color: AppColors.pink)
                    : _line,
              )
          else if (voice.isUnrecognized)
            Text(
              '› comando não reconhecido',
              style: _line.copyWith(color: AppColors.pink),
            ),
          if (plan case VoicePlan(switchesToManual: true))
            const Text(
              'Está em AUTO: o app troca para MANUAL antes.',
              style: _note,
            ),
          if (plan case VoicePlan(blockedByEco: true))
            const Text(
              'Está em ECO: o ESP32 vai ignorar este comando.',
              style: _note,
            ),
          if (voice.isUnrecognized)
            const Text(
              'Use uma das frases da lista, como "liga a bomba".',
              style: _note,
            ),
          if (voice.error case final error?)
            Text(error, style: _note.copyWith(color: AppColors.pink)),
        ],
      ),
    );
  }
}

// Botão rosa com anéis enquanto ouve e anel tracejado girando enquanto anota
class _MicButton extends StatelessWidget {
  const _MicButton({
    required this.isListening,
    required this.isProcessing,
    required this.onTap,
  });

  final bool isListening;
  final bool isProcessing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: switch ((isListening, isProcessing)) {
        (true, _) => 'Parar de ouvir',
        (_, true) => 'Entendendo o comando',
        _ => 'Falar um comando',
      },
      child: GestureDetector(
        onTap: onTap,
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            if (isProcessing) const _SpinningDashedRing(diameter: 128),
            _buildButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildButton() => AnimatedContainer(
    duration: const Duration(milliseconds: 200),
    width: 96,
    height: 96,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: AppColors.pink,
      border: Border.all(color: AppColors.ink, width: 2),
      // O Flutter pinta a última sombra por cima: do anel externo ao interno
      boxShadow: isListening
          ? const [
              BoxShadow(color: AppColors.pinkSoft, spreadRadius: 24),
              BoxShadow(color: AppColors.paper, spreadRadius: 22),
              BoxShadow(color: AppColors.pink, spreadRadius: 12),
              BoxShadow(color: AppColors.paper, spreadRadius: 10),
            ]
          : const [],
    ),
    child: Icon(
      switch ((isListening, isProcessing)) {
        (true, _) => Icons.stop_rounded,
        (_, true) => Icons.edit,
        _ => Icons.mic,
      },
      size: 40,
      color: AppColors.card,
    ),
  );
}

class _SpinningDashedRing extends StatefulWidget {
  const _SpinningDashedRing({required this.diameter});

  final double diameter;

  @override
  State<_SpinningDashedRing> createState() => _SpinningDashedRingState();
}

class _SpinningDashedRingState extends State<_SpinningDashedRing>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RotationTransition(
      turns: _controller,
      child: SizedBox.square(
        dimension: widget.diameter,
        child: const CustomPaint(painter: _DashedRingPainter()),
      ),
    );
  }
}

class _DashedRingPainter extends CustomPainter {
  const _DashedRingPainter();

  static const _dashes = 18;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.green
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final rect = Offset.zero & size;
    const sweep = 2 * math.pi / _dashes;
    for (var i = 0; i < _dashes; i++) {
      canvas.drawArc(rect.deflate(1.5), i * sweep, sweep * 0.55, false, paint);
    }
  }

  @override
  bool shouldRepaint(_DashedRingPainter oldDelegate) => false;
}

// "anotando..." com os pontinhos aparecendo um a um
class _WritingDots extends StatefulWidget {
  const _WritingDots({required this.prefix, required this.style});

  final String prefix;
  final TextStyle style;

  @override
  State<_WritingDots> createState() => _WritingDotsState();
}

class _WritingDotsState extends State<_WritingDots> {
  late final Timer _timer;
  int _dots = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(
      const Duration(milliseconds: 400),
      (_) => setState(() => _dots = (_dots + 1) % 4),
    );
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Pontos que faltam ficam transparentes para o texto não pular
    return Text.rich(
      TextSpan(
        text: widget.prefix,
        style: widget.style,
        children: [
          TextSpan(text: '.' * _dots),
          TextSpan(
            text: '.' * (3 - _dots),
            style: const TextStyle(color: Colors.transparent),
          ),
        ],
      ),
    );
  }
}

// Uma dica por vez no rodapé, trocando sozinha
class _TipTicker extends StatefulWidget {
  const _TipTicker();

  @override
  State<_TipTicker> createState() => _TipTickerState();
}

class _TipTickerState extends State<_TipTicker> {
  late final Timer _timer;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(
      const Duration(seconds: 3),
      (_) => setState(() => _index = (_index + 1) % voiceTipRotation.length),
    );
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 350),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0, 0.4),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      ),
      child: Text(
        'tente: "${voiceTipRotation[_index]}"',
        key: ValueKey(_index),
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 13,
          height: 1.6,
          color: AppColors.inkSoft,
        ),
      ),
    );
  }
}

class _TipsSheet extends StatelessWidget {
  const _TipsSheet();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Frases aceitas', style: AppTextStyles.display(fontSize: 28)),
            const SizedBox(height: 8),
            Transform.rotate(
              angle: -1.5 * math.pi / 180,
              child: Text(
                'acentos e maiúsculas não importam; "liga", "ligar" e '
                '"ativar" valem igual.',
                style: AppTextStyles.handwritten(),
              ),
            ),
            for (final (group, tips) in voiceTipGroups) ...[
              const SizedBox(height: 18),
              Text(group.toUpperCase(), style: AppTextStyles.label()),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [for (final tip in tips) _TipChip(tip)],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TipChip extends StatelessWidget {
  const _TipChip(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.chip,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: AppColors.chipBorder, width: 1.5),
      ),
      child: Text(
        '"$text"',
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
      ),
    );
  }
}
