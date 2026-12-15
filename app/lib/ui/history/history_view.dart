import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_theme.dart';
import '../../domain/models/config.dart';
import '../core/widgets/notice_card.dart';
import '../core/widgets/page_header.dart';
import '../core/widgets/paper_card.dart';
import '../core/widgets/pill.dart';
import '../core/widgets/section_label.dart';
import '../settings/config_view_model.dart';
import 'chart_summary.dart';
import 'history_metric.dart';
import 'history_range.dart';
import 'history_view_model.dart';
import 'reading_events.dart';

class HistoryView extends StatelessWidget {
  const HistoryView({super.key});

  // Pode haver centenas de mudanças num dia de AUTO; mostra só as mais novas
  static const maxEvents = 20;

  @override
  Widget build(BuildContext context) {
    final history = context.watch<HistoryViewModel>();
    final config = context.watch<ConfigViewModel>().saved;
    final summary = history.summary;
    final error = history.error;

    return SafeArea(
      child: RefreshIndicator(
        color: AppColors.pink,
        onRefresh: history.load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            PageHeader(title: 'Histórico', subtitle: history.range.subtitle),
            const SizedBox(height: 14),
            _RangeSelector(
              selected: history.range,
              onSelect: history.selectRange,
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final metric in HistoryMetric.values)
                  Pill(
                    label: metric.label,
                    selected: metric == history.metric,
                    onTap: () => history.selectMetric(metric),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            if (error != null) ...[
              NoticeCard(message: error, highlighted: true),
              const SizedBox(height: 14),
            ],
            if (summary == null)
              if (history.isLoading)
                const _Message('carregando o histórico…')
              else if (error == null)
                const _Message('puxe para baixo para carregar.')
              else
                const SizedBox.shrink()
            else if (summary.isEmpty)
              _Message(
                'nenhuma leitura nos ${history.range.subtitle.toLowerCase()}.\n'
                'assim que a estufa enviar, aparecem aqui.',
              )
            else
              _ChartCard(
                summary: summary,
                metric: history.metric,
                range: history.range,
                config: config,
              ),
            if (history.hasData) ...[
              const SizedBox(height: 14),
              const SectionLabel('Anotações do dia'),
              const SizedBox(height: 8),
              _EventsCard(events: history.events),
            ],
          ],
        ),
      ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({
    required this.summary,
    required this.metric,
    required this.range,
    required this.config,
  });

  final ChartSummary summary;
  final HistoryMetric metric;
  final HistoryRange range;
  final Config config;

  static const _chartHeight = 150.0;

  @override
  Widget build(BuildContext context) {
    final bars = summary.bars;
    final spread =
        '${metric.format(summary.min!)} – ${metric.format(summary.max!)}';

    return PaperCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'MÉDIA',
                      style: AppTextStyles.label().copyWith(fontSize: 10),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      metric.format(summary.average!),
                      style: AppTextStyles.title(fontSize: 34),
                    ),
                  ],
                ),
              ),
              Text(
                spread,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Semantics(
            label:
                'Gráfico de barras de ${metric.label}, '
                '${range.subtitle.toLowerCase()}, '
                'média ${metric.format(summary.average!)}, faixa $spread',
            child: ExcludeSemantics(
              child: Container(
                height: _chartHeight,
                decoration: const BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: AppColors.ink, width: 2),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (var i = 0; i < bars.length; i++) ...[
                      if (i > 0) const SizedBox(width: 3),
                      Expanded(child: _bar(bars[i])),
                    ],
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final i in [0, 6, 12, 18])
                _AxisLabel(range.axisLabel(bars[i].start)),
              const _AxisLabel('agora'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _bar(ChartBar bar) {
    final height = summary.heightOf(bar);
    // Minuto/hora sem leitura: espaço vazio no gráfico
    if (height == null) return const SizedBox.shrink();

    return Container(
      height: _chartHeight * height,
      decoration: BoxDecoration(
        color: metric.isOutOfLimit(bar.average!, config)
            ? AppColors.pink
            : AppColors.green,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(2)),
      ),
    );
  }
}

// Alterna entre a janela recente (1 min por barra) e a de 24 h (1 h por barra)
class _RangeSelector extends StatelessWidget {
  const _RangeSelector({required this.selected, required this.onSelect});

  final HistoryRange selected;
  final ValueChanged<HistoryRange> onSelect;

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
          for (final range in HistoryRange.values)
            Expanded(
              child: Semantics(
                button: true,
                selected: range == selected,
                child: Material(
                  color: range == selected ? AppColors.ink : Colors.transparent,
                  shape: const StadiumBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => onSelect(range),
                    child: SizedBox(
                      height: 34,
                      child: Center(
                        child: Text(
                          range.label,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.5,
                            color: range == selected
                                ? AppColors.card
                                : AppColors.ink,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _AxisLabel extends StatelessWidget {
  const _AxisLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w700,
        color: AppColors.textSecondary,
      ),
    );
  }
}

class _EventsCard extends StatelessWidget {
  const _EventsCard({required this.events});

  final List<ReadingEvent> events;

  @override
  Widget build(BuildContext context) {
    if (events.isEmpty) {
      return const PaperCard(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Text(
          'Nenhuma mudança de bomba, ventilação ou modo nas últimas 24 horas.',
          style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
        ),
      );
    }

    final shown = events.take(HistoryView.maxEvents).toList();
    final hidden = events.length - shown.length;

    return PaperCard(
      child: Column(
        children: [
          for (var i = 0; i < shown.length; i++)
            _EventRow(
              event: shown[i],
              showDivider: i < shown.length - 1 || hidden > 0,
            ),
          if (hidden > 0)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(
                hidden == 1
                    ? '+1 anotação mais antiga'
                    : '+$hidden anotações mais antigas',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _EventRow extends StatelessWidget {
  const _EventRow({required this.event, required this.showDivider});

  final ReadingEvent event;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: showDivider
            ? const Border(bottom: BorderSide(color: AppColors.rowDivider))
            : null,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            formatEventTime(event.time),
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.pink,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              event.description,
              style: const TextStyle(fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: AppTextStyles.handwritten(fontSize: 22),
      ),
    );
  }
}
