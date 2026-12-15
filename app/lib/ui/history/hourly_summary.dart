import '../../domain/models/reading.dart';
import 'history_metric.dart';

const historyHours = 24;

/// Início da janela: a hora cheia de 23 h atrás, para a última barra ser a hora atual.
DateTime historyWindowStart(DateTime now) => DateTime(
  now.year,
  now.month,
  now.day,
  now.hour,
).subtract(const Duration(hours: historyHours - 1));

typedef HourlyBar = ({DateTime start, double? average});

/// Barras por hora e estatísticas de uma grandeza nas últimas 24 h.
class HourlySummary {
  const HourlySummary({
    required this.bars,
    required this.average,
    required this.min,
    required this.max,
  });

  factory HourlySummary.from(
    List<Reading> readings,
    HistoryMetric metric,
    DateTime now,
  ) {
    final start = historyWindowStart(now);
    final sums = List.filled(historyHours, 0.0);
    final counts = List.filled(historyHours, 0);
    double? min;
    double? max;
    var total = 0.0;
    var count = 0;

    for (final reading in readings) {
      final value = metric.valueOf(reading)?.toDouble();
      final createdAt = reading.createdAt;
      if (value == null || createdAt == null) continue;

      final hour = createdAt.toLocal().difference(start).inHours;
      if (createdAt.isBefore(start) || hour >= historyHours) continue;

      sums[hour] += value;
      counts[hour]++;
      total += value;
      count++;
      if (min == null || value < min) min = value;
      if (max == null || value > max) max = value;
    }

    return HourlySummary(
      bars: [
        for (var hour = 0; hour < historyHours; hour++)
          (
            start: start.add(Duration(hours: hour)),
            average: counts[hour] == 0 ? null : sums[hour] / counts[hour],
          ),
      ],
      average: count == 0 ? null : total / count,
      min: min,
      max: max,
    );
  }

  final List<HourlyBar> bars;
  final double? average;
  final double? min;
  final double? max;

  bool get isEmpty => average == null;

  /// Altura da barra (0–1): a menor média fica em 18% para continuar visível.
  double? heightOf(HourlyBar bar) {
    final value = bar.average;
    if (value == null) return null;

    final averages = bars.map((bar) => bar.average).nonNulls;
    final lowest = averages.reduce((a, b) => a < b ? a : b);
    final highest = averages.reduce((a, b) => a > b ? a : b);
    final spread = highest - lowest;

    return 0.18 + 0.82 * (spread == 0 ? 0 : (value - lowest) / spread);
  }
}
