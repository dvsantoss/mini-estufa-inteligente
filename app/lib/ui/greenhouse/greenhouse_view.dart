import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_theme.dart';
import '../../domain/models/reading.dart';
import '../core/widgets/paper_card.dart';
import '../core/widgets/pill.dart';
import '../core/widgets/section_label.dart';
import 'dashboard_view_model.dart';
import 'reading_age.dart';

/// Aba de pasta do dashboard. Guarda rótulo, unidade, sensor e faixa de
/// referência de cada grandeza monitorada.
enum SensorTab {
  temp('TEMP', 'DHT', 26, 28),
  solo('SOLO', 'solo', 35, 60),
  ar('AR', 'DHT', 50, 70),
  luz('LUZ', 'LDR', 40, 90);

  const SensorTab(this.label, this.sensor, this.refMin, this.refMax);

  final String label;
  final String sensor;
  final double refMin;
  final double refMax;

  num? valueOf(Reading reading) => switch (this) {
    temp => reading.temperature,
    solo => reading.soilMoisture,
    ar => reading.airHumidity,
    luz => reading.luminosity,
  };

  /// Valor grande com o separador decimal em vírgula (ex.: `25,3°`, `42%`).
  String format(Reading reading) {
    final value = valueOf(reading);
    if (value == null) return '—';

    final text = switch (this) {
      temp => value.toStringAsFixed(1).replaceAll('.', ','),
      solo || ar || luz => value.round().toString(),
    };
    return '$text${unitOf(this)}';
  }

  static String unitOf(SensorTab tab) => tab == SensorTab.temp ? '°' : '%';

  List<({String label, String value})> statusLines(Reading reading) =>
      switch (this) {
        temp => [
          (label: 'Cooler', value: _onOff(reading.isCoolerOn)),
          (label: 'Janela', value: reading.isWindowOpen == true ? 'aberta' : 'fechada'),
        ],
        solo => [
          (label: 'Bomba', value: _onOff(reading.isPumpOn)),
          (label: 'Segurança', value: reading.isSafetyOn == true ? 'SEC ON' : 'SEC OFF'),
        ],
        ar || luz => [(label: 'Só monitoramento', value: '—')],
      };

  List<({String label, bool active})> comingSoonFor(Reading reading) =>
      switch (this) {
        temp => [
          (label: 'Ventilação máx.', active: reading.maxVentilation ?? false),
          (label: 'Modo econômico', active: reading.ecoMode ?? false),
        ],
        solo => [
          (label: 'Irrigação rápida', active: reading.quickIrrigation ?? false),
        ],
        ar || luz => const [],
      };

  static String _onOff(bool? on) => on == true ? 'ligado' : 'desligado';
}

class GreenhouseView extends StatefulWidget {
  const GreenhouseView({super.key});

  @override
  State<GreenhouseView> createState() => _GreenhouseViewState();
}

class _GreenhouseViewState extends State<GreenhouseView> {
  SensorTab _tab = SensorTab.temp;

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<DashboardViewModel>();

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
        children: [
          _Header(offline: viewModel.isOffline),
          const SizedBox(height: 16),
          _SensorTabBar(selected: _tab, onSelected: (t) => setState(() => _tab = t)),
          const SizedBox(height: 14),
          _buildBody(viewModel),
        ],
      ),
    );
  }

  Widget _buildBody(DashboardViewModel viewModel) {
    final reading = viewModel.reading;
    final error = viewModel.error;

    if (viewModel.isLoading) {
      return const _CenteredState(
        icon: Icons.hourglass_top_rounded,
        message: 'Carregando leituras…',
      );
    }

    if (error != null) {
      return _CenteredState(icon: Icons.cloud_off_rounded, message: error);
    }

    if (reading == null) {
      return const _CenteredState(
        icon: Icons.eco_outlined,
        message: 'Ainda não há leituras.\nAssim que a estufa enviar, aparecem aqui.',
      );
    }

    final alert = reading.alertMessage;
    final offline = viewModel.isOffline;
    final comingSoon = _tab.comingSoonFor(reading);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (offline) ...[
          _OfflineCard(
            ageLabel: formatReadingAge(reading.createdAt, DateTime.now()),
          ),
          const SizedBox(height: 14),
        ],
        if (alert != null) ...[
          _AlertCard(message: alert),
          const SizedBox(height: 14),
        ],
        // Último valor conhecido fica esmaecido enquanto estiver sem sinal.
        Opacity(
          opacity: offline ? 0.5 : 1,
          child: _SensorPanel(tab: _tab, reading: reading),
        ),
        if (comingSoon.isNotEmpty) ...[
          const SizedBox(height: 14),
          _ComingSoonBlock(items: comingSoon),
        ],
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.offline});

  final bool offline;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('estufa', style: AppTextStyles.logo()),
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.only(left: 4),
                child: Text(
                  'DIÁRIO DE CULTIVO',
                  style: AppTextStyles.label(color: AppColors.green),
                ),
              ),
              const SizedBox(height: 12),
              _OnlineBadge(offline: offline),
            ],
          ),
        ),
        const _Illustration(),
      ],
    );
  }
}

class _Illustration extends StatelessWidget {
  const _Illustration();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(
        color: AppColors.card,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.ink, width: 2),
      ),
      child: const Icon(Icons.yard_rounded, size: 40, color: AppColors.green),
    );
  }
}

class _OnlineBadge extends StatelessWidget {
  const _OnlineBadge({required this.offline});

  final bool offline;

  @override
  Widget build(BuildContext context) {
    final color = offline ? AppColors.pink : AppColors.green;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.ink, width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, size: 8, color: AppColors.card),
          const SizedBox(width: 6),
          Text(
            offline ? 'SEM SINAL' : 'ESP32 ONLINE',
            style: const TextStyle(
              color: AppColors.card,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}

class _SensorTabBar extends StatelessWidget {
  const _SensorTabBar({required this.selected, required this.onSelected});

  final SensorTab selected;
  final ValueChanged<SensorTab> onSelected;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final tab in SensorTab.values) ...[
          if (tab != SensorTab.values.first) const SizedBox(width: 8),
          Expanded(
            child: _FolderTab(
              label: tab.label,
              active: tab == selected,
              onTap: () => onSelected(tab),
            ),
          ),
        ],
      ],
    );
  }
}

class _FolderTab extends StatelessWidget {
  const _FolderTab({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: active ? AppColors.ink : AppColors.card,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
          border: Border.all(color: AppColors.ink, width: 1.5),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.5,
            color: active ? AppColors.card : AppColors.ink,
          ),
        ),
      ),
    );
  }
}

class _SensorPanel extends StatelessWidget {
  const _SensorPanel({required this.tab, required this.reading});

  final SensorTab tab;
  final Reading reading;

  @override
  Widget build(BuildContext context) {
    return PaperCard(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tab.label,
                      style: AppTextStyles.label(color: AppColors.green),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      tab.format(reading),
                      style: AppTextStyles.display(),
                    ),
                  ],
                ),
              ),
              _ReadingMeta(reading: reading),
            ],
          ),
          const SizedBox(height: 16),
          for (final line in tab.statusLines(reading)) _StatusRow(line: line),
          const SizedBox(height: 16),
          _RangeBar(
            min: tab.refMin,
            max: tab.refMax,
            value: tab.valueOf(reading),
            unit: SensorTab.unitOf(tab),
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
    final mode = reading.mode;
    final modeLabel = switch (mode) {
      null => '—',
      _ => mode.text,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text('LEITURA', style: AppTextStyles.label()),
        const SizedBox(height: 4),
        Text(
          formatReadingAge(reading.createdAt, DateTime.now()),
          style: AppTextStyles.handwritten(fontSize: 18),
        ),
        const SizedBox(height: 8),
        Pill(label: modeLabel, selected: true, color: AppColors.green),
      ],
    );
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow({required this.line});

  final ({String label, String value}) line;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              line.label,
              style: AppTextStyles.handwritten(fontSize: 19),
            ),
          ),
          Text(
            line.value,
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

class _RangeBar extends StatelessWidget {
  const _RangeBar({
    required this.min,
    required this.max,
    required this.value,
    required this.unit,
  });

  final double min;
  final double max;
  final num? value;
  final String unit;

  @override
  Widget build(BuildContext context) {
    // Posição do marcador na faixa, limitada entre 0 e 1.
    final fraction = value == null
        ? null
        : ((value! - min) / (max - min)).clamp(0.0, 1.0);

    return Column(
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            return SizedBox(
              height: 20,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 5,
                    child: Container(
                      height: 10,
                      decoration: BoxDecoration(
                        color: AppColors.switchOff,
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(color: AppColors.ink, width: 1.5),
                      ),
                    ),
                  ),
                  if (fraction != null)
                    Positioned(
                      left: (fraction * width - 10).clamp(0, width - 20),
                      top: 0,
                      child: Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          color: AppColors.pink,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.ink, width: 2),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('${_fmt(min)} $unit', style: _rangeLabelStyle),
            Text(
              value == null ? '—' : 'ideal ${_fmt(min)}–${_fmt(max)} $unit',
              style: _rangeLabelStyle,
            ),
            Text('${_fmt(max)} $unit', style: _rangeLabelStyle),
          ],
        ),
      ],
    );
  }

  static String _fmt(double v) =>
      v == v.roundToDouble() ? v.round().toString() : v.toStringAsFixed(1).replaceAll('.', ',');

  static const _rangeLabelStyle = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w700,
    color: AppColors.textSecondary,
  );
}

class _ComingSoonBlock extends StatelessWidget {
  const _ComingSoonBlock({required this.items});

  final List<({String label, bool active})> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionLabel('Em breve'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final item in items)
              Pill(
                label: item.label,
                selected: item.active,
                color: item.active ? AppColors.green : AppColors.textSecondary,
              ),
          ],
        ),
      ],
    );
  }
}

class _OfflineCard extends StatelessWidget {
  const _OfflineCard({required this.ageLabel});

  final String ageLabel;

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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.wifi_off_rounded, color: AppColors.pink),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Última leitura $ageLabel',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'A estufa segue no automático localmente. Confira se o '
                  'ESP32 está no roteador; redes com página de login não '
                  'funcionam.',
                  style: AppTextStyles.handwritten(fontSize: 17),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AlertCard extends StatelessWidget {
  const _AlertCard({required this.message});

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
          const Icon(Icons.warning_amber_rounded, color: AppColors.pink),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: AppTextStyles.handwritten(fontSize: 18),
            ),
          ),
        ],
      ),
    );
  }
}

class _CenteredState extends StatelessWidget {
  const _CenteredState({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 16),
      child: Column(
        children: [
          Icon(icon, size: 48, color: AppColors.textSecondary),
          const SizedBox(height: 16),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTextStyles.handwritten(fontSize: 20),
          ),
        ],
      ),
    );
  }
}
