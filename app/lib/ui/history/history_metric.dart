import '../../domain/models/config.dart';
import '../../domain/models/reading.dart';

/// Grandeza escolhida nos chips do histórico.
enum HistoryMetric {
  temp('TEMP'),
  ar('AR'),
  solo('SOLO'),
  luz('LUZ');

  const HistoryMetric(this.label);

  final String label;

  num? valueOf(Reading reading) => switch (this) {
    temp => reading.temperature,
    ar => reading.airHumidity,
    solo => reading.soilMoisture,
    luz => reading.luminosity,
  };

  // Ex.: "25,3 °C", "42%"
  String format(double value) => switch (this) {
    temp => '${value.toStringAsFixed(1).replaceAll('.', ',')} °C',
    ar || solo || luz => '${value.round()}%',
  };

  /// Fora do limite da automação: liga a ventilação (temp) ou a irrigação (solo).
  bool isOutOfLimit(double value, Config config) => switch (this) {
    temp => value >= config.temperatureMax,
    solo => value < config.soilMoistureMin,
    ar || luz => false,
  };
}
