import 'package:estufa/domain/models/config.dart';
import 'package:estufa/domain/models/reading.dart';
import 'package:estufa/ui/history/chart_summary.dart';
import 'package:estufa/ui/history/history_metric.dart';
import 'package:estufa/ui/history/history_range.dart';
import 'package:flutter_test/flutter_test.dart';

Reading _at(DateTime time, {double? temperature, int? soil}) =>
    Reading.fromMap({
      'created_at': time.toUtc().toIso8601String(),
      'temperatura': ?temperature,
      'umidadeSolo': ?soil,
    });

void main() {
  final now = DateTime(2026, 12, 15, 14, 40, 30);
  const config = Config(
    soilMoistureMin: 35,
    temperatureMax: 28,
    profile: 'Hortaliças',
  );

  group('HistoryRange', () {
    test('a janela começa 23 barras antes da atual, alinhada', () {
      expect(HistoryRange.day.windowStart(now), DateTime(2026, 12, 14, 15));
      expect(
        HistoryRange.recent.windowStart(now),
        DateTime(2026, 12, 15, 14, 17),
      );
    });

    test('rótulo do eixo por hora ou por minuto', () {
      final time = DateTime(2026, 12, 15, 9, 5);
      expect(HistoryRange.day.axisLabel(time), '09h');
      expect(HistoryRange.recent.axisLabel(time), '09:05');
    });
  });

  group('ChartSummary 24 h', () {
    test('agrupa por hora com média, mínimo e máximo', () {
      final summary = ChartSummary.from(
        [
          _at(DateTime(2026, 12, 15, 14, 5), temperature: 26),
          _at(DateTime(2026, 12, 15, 14, 30), temperature: 28),
          _at(DateTime(2026, 12, 14, 15, 0), temperature: 24),
        ],
        HistoryMetric.temp,
        HistoryRange.day,
        now,
      );

      expect(summary.bars, hasLength(24));
      expect(summary.bars.first.start, DateTime(2026, 12, 14, 15));
      expect(summary.bars.first.average, 24);
      expect(summary.bars.last.average, 27);
      expect(summary.bars[10].average, isNull);
      expect(summary.average, 26);
      expect(summary.min, 24);
      expect(summary.max, 28);
    });

    test('ignora leituras fora da janela e sem valor da grandeza', () {
      final summary = ChartSummary.from(
        [
          _at(DateTime(2026, 12, 14, 14, 59), temperature: 40),
          _at(DateTime(2026, 12, 15, 9), soil: 50),
        ],
        HistoryMetric.temp,
        HistoryRange.day,
        now,
      );

      expect(summary.isEmpty, isTrue);
      expect(summary.bars.every((bar) => bar.average == null), isTrue);
    });
  });

  group('ChartSummary recente', () {
    test('uma barra por minuto; estufa ligada há 3 min enche as últimas', () {
      final summary = ChartSummary.from(
        [
          _at(DateTime(2026, 12, 15, 13, 0), temperature: 40),
          _at(DateTime(2026, 12, 15, 14, 38, 10), temperature: 25),
          _at(DateTime(2026, 12, 15, 14, 38, 50), temperature: 27),
          _at(DateTime(2026, 12, 15, 14, 40, 20), temperature: 28),
        ],
        HistoryMetric.temp,
        HistoryRange.recent,
        now,
      );
      final bars = summary.bars;

      expect(bars.last.start, DateTime(2026, 12, 15, 14, 40));
      expect(bars[21].average, 26);
      expect(bars[22].average, isNull);
      expect(bars[23].average, 28);
      expect(summary.average, closeTo(80 / 3, 1e-9));
      expect(summary.max, 28);
    });
  });

  test('altura vai de 18% (menor média) a 100% (maior)', () {
    final summary = ChartSummary.from(
      [
        _at(DateTime(2026, 12, 15, 12), soil: 30),
        _at(DateTime(2026, 12, 15, 13), soil: 40),
        _at(DateTime(2026, 12, 15, 14), soil: 50),
      ],
      HistoryMetric.solo,
      HistoryRange.day,
      now,
    );
    final bars = summary.bars;

    expect(summary.heightOf(bars[21]), closeTo(0.18, 1e-9));
    expect(summary.heightOf(bars[22]), closeTo(0.59, 1e-9));
    expect(summary.heightOf(bars[23]), closeTo(1, 1e-9));
    expect(summary.heightOf(bars[0]), isNull);
  });

  group('HistoryMetric', () {
    test('formata temperatura com uma casa e o resto em %', () {
      expect(HistoryMetric.temp.format(25.34), '25,3 °C');
      expect(HistoryMetric.solo.format(41.6), '42%');
    });

    test('limite segue a config: temp >= máx e solo < mín', () {
      expect(HistoryMetric.temp.isOutOfLimit(28, config), isTrue);
      expect(HistoryMetric.temp.isOutOfLimit(27.9, config), isFalse);
      expect(HistoryMetric.solo.isOutOfLimit(34, config), isTrue);
      expect(HistoryMetric.solo.isOutOfLimit(35, config), isFalse);
      expect(HistoryMetric.ar.isOutOfLimit(99, config), isFalse);
    });
  });
}
