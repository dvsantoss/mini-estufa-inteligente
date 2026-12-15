import 'package:estufa/domain/models/config.dart';
import 'package:estufa/domain/models/reading.dart';
import 'package:estufa/ui/history/history_metric.dart';
import 'package:estufa/ui/history/hourly_summary.dart';
import 'package:flutter_test/flutter_test.dart';

Reading _at(DateTime time, {double? temperature, int? soil}) =>
    Reading.fromMap({
      'created_at': time.toUtc().toIso8601String(),
      'temperatura': ?temperature,
      'umidadeSolo': ?soil,
    });

void main() {
  final now = DateTime(2026, 12, 15, 14, 40);
  const config = Config(
    soilMoistureMin: 35,
    temperatureMax: 28,
    profile: 'Hortaliças',
  );

  test('a janela começa na hora cheia de 23 h atrás', () {
    expect(historyWindowStart(now), DateTime(2026, 12, 14, 15));
  });

  group('HourlySummary', () {
    test('agrupa por hora com média, mínimo e máximo', () {
      final summary = HourlySummary.from(
        [
          _at(DateTime(2026, 12, 15, 14, 5), temperature: 26),
          _at(DateTime(2026, 12, 15, 14, 30), temperature: 28),
          _at(DateTime(2026, 12, 14, 15, 0), temperature: 24),
        ],
        HistoryMetric.temp,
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
      final summary = HourlySummary.from(
        [
          _at(DateTime(2026, 12, 14, 14, 59), temperature: 40),
          _at(DateTime(2026, 12, 15, 9), soil: 50),
        ],
        HistoryMetric.temp,
        now,
      );

      expect(summary.isEmpty, isTrue);
      expect(summary.bars.every((bar) => bar.average == null), isTrue);
    });

    test('altura vai de 18% (menor média) a 100% (maior)', () {
      final summary = HourlySummary.from(
        [
          _at(DateTime(2026, 12, 15, 12), soil: 30),
          _at(DateTime(2026, 12, 15, 13), soil: 40),
          _at(DateTime(2026, 12, 15, 14), soil: 50),
        ],
        HistoryMetric.solo,
        now,
      );
      final bars = summary.bars;

      expect(summary.heightOf(bars[21]), closeTo(0.18, 1e-9));
      expect(summary.heightOf(bars[22]), closeTo(0.59, 1e-9));
      expect(summary.heightOf(bars[23]), closeTo(1, 1e-9));
      expect(summary.heightOf(bars[0]), isNull);
    });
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
