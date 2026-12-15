import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_theme.dart';
import '../../domain/models/config.dart';
import '../../domain/models/greenhouse_mode.dart';
import '../../domain/models/reading.dart';
import '../core/widgets/dotted_paper.dart';
import '../core/widgets/notice_card.dart';
import '../settings/config_view_model.dart';
import 'dashboard_view_model.dart';
import 'illustrations.dart';
import 'reading_age.dart';
import 'sensor_tab.dart';

double _radians(double degrees) => degrees * math.pi / 180;

class GreenhouseView extends StatefulWidget {
  const GreenhouseView({super.key});

  @override
  State<GreenhouseView> createState() => _GreenhouseViewState();
}

class _GreenhouseViewState extends State<GreenhouseView> {
  SensorTab _tab = SensorTab.temp;

  @override
  Widget build(BuildContext context) {
    final dashboard = context.watch<DashboardViewModel>();
    final config = context.watch<ConfigViewModel>().saved;
    final reading = dashboard.reading;
    final offline = dashboard.isOffline;
    final error = dashboard.error;

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: _Header(offline: offline)),
          if (dashboard.isLoading)
            const _MessageSliver('carregando leituras…')
          else if (error != null)
            _MessageSliver(error)
          else if (reading == null)
            const _MessageSliver(
              'ainda não há leituras.\n'
              'assim que a estufa enviar, aparecem aqui.',
            )
          else ...[
            if (offline)
              SliverToBoxAdapter(child: _OfflineNotice(reading: reading)),
            if (reading.alertMessage case final alert?)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 0, 22, 16),
                  child: NoticeCard(
                    title: 'Falha de sensor',
                    message: alert,
                    highlighted: true,
                  ),
                ),
              ),
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Column(
                  children: [
                    _FolderTabs(
                      selected: _tab,
                      onSelected: (tab) => setState(() => _tab = tab),
                    ),
                    Expanded(
                      // Último valor conhecido fica esmaecido sem sinal
                      child: Opacity(
                        opacity: offline ? 0.5 : 1,
                        child: _SensorPanel(
                          tab: _tab,
                          reading: reading,
                          config: config,
                          sendInterval: dashboard.sendInterval,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.offline});

  final bool offline;

  @override
  Widget build(BuildContext context) {
    final titleRow = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'estufa',
                style: AppTextStyles.logo(fontSize: offline ? 46 : 58),
              ),
              if (!offline) ...[
                const SizedBox(height: 2),
                Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: Text(
                    'DIÁRIO DE CULTIVO',
                    style: AppTextStyles.label(color: AppColors.green)
                        .copyWith(fontSize: 12, letterSpacing: 2.9),
                  ),
                ),
              ],
            ],
          ),
        ),
        _Stamp(offline: offline),
      ],
    );

    // Sem sinal o cabeçalho fica compacto, como na tela 2f
    if (offline) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(22, 8, 22, 16),
        child: titleRow,
      );
    }

    // Altura mínima do design; cresce se a fonte do sistema for maior
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 250),
      child: Stack(
        children: [
          const Positioned(right: 0, top: 104, child: GreenhouseIllustration()),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 6, 22, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                titleRow,
                const SizedBox(height: 12),
                const _Tagline(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Carimbo redondo "ESP32 ● ONLINE" / "SEM SINAL"
class _Stamp extends StatelessWidget {
  const _Stamp({required this.offline});

  final bool offline;

  @override
  Widget build(BuildContext context) {
    final color = offline ? AppColors.pink : AppColors.ink;
    final textStyle = TextStyle(
      fontSize: offline ? 9 : 8,
      fontWeight: FontWeight.w700,
      letterSpacing: 1,
      height: 1.2,
      color: color,
    );

    return Semantics(
      label: offline ? 'Estufa sem sinal' : 'Estufa online',
      child: Transform.rotate(
        angle: _radians(offline ? 10 : -8),
        child: Container(
          width: 78,
          height: 78,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.paper,
            shape: BoxShape.circle,
            border: Border.all(color: color, width: 2),
          ),
          child: Container(
            width: 62,
            height: 62,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: color),
            ),
            child: ExcludeSemantics(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: offline
                    ? [
                        Text('SEM', style: textStyle),
                        Text('SINAL', style: textStyle),
                      ]
                    : [
                        Text('ESP32', style: textStyle),
                        Text(
                          '●',
                          style: textStyle.copyWith(
                            fontSize: 13,
                            color: AppColors.green,
                          ),
                        ),
                        Text('ONLINE', style: textStyle),
                      ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Tagline extends StatelessWidget {
  const _Tagline();

  @override
  Widget build(BuildContext context) {
    final style = AppTextStyles.handwritten().copyWith(color: AppColors.ink);

    return Transform.rotate(
      angle: _radians(-6),
      alignment: Alignment.centerLeft,
      child: SizedBox(
        width: 120,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('regar,', style: style, softWrap: false),
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Text('ventilar,', style: style, softWrap: false),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 14),
              child: Text('crescer.', style: style, softWrap: false),
            ),
            Container(
              width: 62,
              height: 3,
              margin: const EdgeInsets.only(left: 18, top: 4),
              decoration: BoxDecoration(
                color: AppColors.pink,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OfflineNotice extends StatelessWidget {
  const _OfflineNotice({required this.reading});

  final Reading reading;

  @override
  Widget build(BuildContext context) {
    final ago = formatReadingAge(reading.createdAt, DateTime.now());
    final localState = reading.mode == GreenhouseMode.manual
        ? 'A estufa mantém o último estado do modo manual.'
        : 'A estufa segue no automático localmente.';

    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 0, 22, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          NoticeCard(
            title: 'Última leitura $ago',
            message:
                '$localState Confira se o ESP32 está no roteador do '
                'celular — redes com página de login não funcionam.',
          ),
          const SizedBox(height: 16),
          Transform.rotate(
            angle: _radians(-1.5),
            child: Text(
              'comandos enviados agora ficam na fila até a estufa voltar.',
              style: AppTextStyles.handwritten(),
            ),
          ),
        ],
      ),
    );
  }
}

class _FolderTabs extends StatelessWidget {
  const _FolderTabs({required this.selected, required this.onSelected});

  final SensorTab selected;
  final ValueChanged<SensorTab> onSelected;

  // Cores das abas de trás, em rodízio
  static const _inactiveColors = [
    AppColors.tabSand,
    AppColors.tabPink,
    AppColors.tabSage,
  ];

  @override
  Widget build(BuildContext context) {
    var inactiveIndex = 0;

    return SizedBox(
      height: 46,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final tab in SensorTab.values)
            Flexible(
              child: _FolderTab(
                label: tab.label,
                active: tab == selected,
                color: tab == selected
                    ? AppColors.card
                    : _inactiveColors[inactiveIndex++ % _inactiveColors.length],
                onTap: () => onSelected(tab),
              ),
            ),
        ],
      ),
    );
  }
}

class _FolderTab extends StatelessWidget {
  const _FolderTab({
    required this.label,
    required this.active,
    required this.color,
    required this.onTap,
  });

  final String label;
  final bool active;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: active,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: active ? 46 : 38,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
          ),
          // Encolhe o rótulo em telas estreitas em vez de estourar a fileira
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.4,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SensorPanel extends StatelessWidget {
  const _SensorPanel({
    required this.tab,
    required this.reading,
    required this.config,
    required this.sendInterval,
  });

  final SensorTab tab;
  final Reading reading;
  final Config config;
  final Duration sendInterval;

  @override
  Widget build(BuildContext context) {
    final specials = tab.specials(reading);
    final zone = tab.zone(config);

    return DottedPaper(
      color: AppColors.card,
      dotColor: AppColors.cardDot,
      borderRadius: const BorderRadius.only(topRight: Radius.circular(18)),
      child: Stack(
        children: [
          const Positioned(
            right: 0,
            bottom: 0,
            child: FlowerBranchIllustration(),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              tab.format(reading),
                              style: AppTextStyles.display(
                                fontSize: 64,
                                shadowOffset: 4,
                              ).copyWith(height: 0.95),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            tab.title,
                            style: AppTextStyles.label().copyWith(
                              letterSpacing: 2,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    _ReadingMeta(reading: reading),
                  ],
                ),
                const SizedBox(height: 12),
                FractionallySizedBox(
                  widthFactor: 0.62,
                  alignment: Alignment.centerLeft,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final row in tab.rows(
                        reading,
                        config,
                        sendInterval: sendInterval,
                      ))
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: const BoxDecoration(
                            border: Border(
                              bottom: BorderSide(color: AppColors.border),
                            ),
                          ),
                          child: Text(
                            row,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      const SizedBox(height: 12),
                      _ZoneBar(
                        value: tab.valueOf(reading)?.toDouble(),
                        zone: zone,
                        scaleMax: tab.scaleMax,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        tab.zoneText(config),
                        style: AppTextStyles.label().copyWith(
                          fontSize: 10,
                          letterSpacing: 1.6,
                        ),
                      ),
                    ],
                  ),
                ),
                if (specials.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(
                    'FUNÇÕES ESPECIAIS',
                    style: AppTextStyles.label().copyWith(letterSpacing: 2),
                  ),
                  const SizedBox(height: 12),
                  for (final special in specials)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: _SpecialChip(
                        label: special.label,
                        active: special.active,
                      ),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReadingMeta extends StatelessWidget {
  const _ReadingMeta({required this.reading});

  final Reading reading;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            'LEITURA',
            style: AppTextStyles.label().copyWith(letterSpacing: 1.8),
          ),
          const SizedBox(height: 2),
          Text(
            formatReadingAge(reading.createdAt, DateTime.now()),
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: AppColors.green, width: 1.5),
            ),
            child: Text(
              'MODO ${reading.mode?.text ?? '—'}',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.3,
                color: AppColors.green,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Barra de 0 até scaleMax com a zona de referência em rosa claro e o valor atual
class _ZoneBar extends StatelessWidget {
  const _ZoneBar({
    required this.value,
    required this.zone,
    required this.scaleMax,
  });

  final double? value;
  final SensorZone zone;
  final double scaleMax;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 16,
      width: double.infinity,
      child: CustomPaint(
        painter: _ZoneBarPainter(value: value, zone: zone, scaleMax: scaleMax),
      ),
    );
  }
}

class _ZoneBarPainter extends CustomPainter {
  const _ZoneBarPainter({
    required this.value,
    required this.zone,
    required this.scaleMax,
  });

  final double? value;
  final SensorZone zone;
  final double scaleMax;

  double _x(double v, double width) => (v / scaleMax).clamp(0.0, 1.0) * width;

  @override
  void paint(Canvas canvas, Size size) {
    const trackTop = 4.0;
    const trackHeight = 8.0;
    const radius = Radius.circular(4);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, trackTop, size.width, trackHeight),
        radius,
      ),
      Paint()..color = AppColors.switchOff,
    );

    final zoneLeft = _x(zone.min, size.width);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          zoneLeft,
          trackTop,
          _x(zone.max, size.width) - zoneLeft,
          trackHeight,
        ),
        radius,
      ),
      Paint()..color = AppColors.pinkSoft,
    );

    final current = value;
    if (current == null) return;
    final markerX = _x(current, size.width).clamp(0.0, size.width - 3);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(markerX, 0, 3, size.height),
        const Radius.circular(2),
      ),
      Paint()..color = AppColors.pink,
    );
  }

  @override
  bool shouldRepaint(_ZoneBarPainter oldDelegate) =>
      oldDelegate.value != value ||
      oldDelegate.zone != zone ||
      oldDelegate.scaleMax != scaleMax;
}

class _SpecialChip extends StatelessWidget {
  const _SpecialChip({required this.label, required this.active});

  final String label;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$label ${active ? 'ativa' : 'desligada'}',
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            color: active ? AppColors.pink : AppColors.chip,
            borderRadius: BorderRadius.circular(99),
            border: Border.all(
              color: active ? AppColors.ink : AppColors.chipBorder,
              width: 1.5,
            ),
          ),
          child: Text(label, style: const TextStyle(fontSize: 14)),
        ),
      ),
    );
  }
}

class _MessageSliver extends StatelessWidget {
  const _MessageSliver(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return SliverFillRemaining(
      hasScrollBody: false,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: AppTextStyles.handwritten(fontSize: 22),
          ),
        ),
      ),
    );
  }
}
