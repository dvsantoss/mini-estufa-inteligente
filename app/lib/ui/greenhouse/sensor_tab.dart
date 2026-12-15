import '../../domain/models/config.dart';
import '../../domain/models/reading.dart';
import '../core/format.dart';

typedef SensorZone = ({double min, double max});

/// Aba de pasta do dashboard: rótulos, escala da barra e zona de referência.
///
/// Temperatura e solo seguem os limites salvos na `config`; ar e luz só têm
/// referência fixa, pois não acionam nada.
enum SensorTab {
  temp('TEMP', 'TEMPERATURA · DHT', 40),
  solo('SOLO', 'UMIDADE DO SOLO', 100),
  ar('AR', 'UMIDADE DO AR · DHT', 100),
  luz('LUZ', 'LUMINOSIDADE · LDR', 100);

  const SensorTab(this.label, this.title, this.scaleMax);

  final String label;
  final String title;

  // Fim da barra de faixa (0 até scaleMax)
  final double scaleMax;

  static const _airZone = (min: 50.0, max: 70.0);
  static const _lightZone = (min: 40.0, max: 90.0);

  num? valueOf(Reading reading) => switch (this) {
    temp => reading.temperature,
    solo => reading.soilMoisture,
    ar => reading.airHumidity,
    luz => reading.luminosity,
  };

  /// Valor grande com vírgula decimal (ex.: `25,3°`, `42%`).
  String format(Reading reading) {
    final value = valueOf(reading);
    if (value == null) return '—';

    return switch (this) {
      temp => '${value.toStringAsFixed(1).replaceAll('.', ',')}°',
      solo || ar || luz => '${value.round()}%',
    };
  }

  SensorZone zone(Config config) => switch (this) {
    temp => (min: config.temperatureMin, max: config.temperatureMax),
    solo => (
      min: config.soilMoistureMin.toDouble(),
      max: config.soilMoistureMax.toDouble(),
    ),
    ar => _airZone,
    luz => _lightZone,
  };

  String zoneText(Config config) => switch (this) {
    temp =>
      'ZONA ${formatDecimal(config.temperatureMin)}–'
          '${formatDecimal(config.temperatureMax)} °C · HISTERESE',
    solo =>
      'IRRIGA ${config.soilMoistureMin}% → PARA ${config.soilMoistureMax}%',
    ar => 'REFERÊNCIA ${_airZone.min.round()}–${_airZone.max.round()}%',
    luz => 'REFERÊNCIA ${_lightZone.min.round()}–${_lightZone.max.round()}%',
  };

  List<String> rows(
    Reading reading,
    Config config, {
    required Duration sendInterval,
  }) => switch (this) {
    temp => [
      reading.isCoolerOn == true ? 'Cooler ligado' : 'Cooler desligado',
      reading.isWindowOpen == true ? 'Janela aberta' : 'Janela fechada',
      'Liga em ${formatDecimal(config.temperatureMax)} °C',
    ],
    solo => [
      reading.isPumpOn == true ? 'Bomba ligada' : 'Bomba desligada',
      reading.isSafetyOn == false ? 'Segurança off' : 'Segurança ativa',
      reading.isSafetyOn == false ? 'Sem tempo máximo' : 'Máx. 15 s ligada',
    ],
    ar => [
      'Leitura a cada ${sendInterval.inSeconds} s',
      'Sem atuador',
      'Só monitoramento',
    ],
    luz => [
      (reading.luminosity ?? 0) >= _lightZone.min ? 'Dia claro' : 'Pouca luz',
      'Sem atuador',
      'Só monitoramento',
    ],
  };

  /// Funções especiais ligadas a esta grandeza, com o estado da leitura.
  List<({String label, bool active})> specials(Reading reading) =>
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
}
