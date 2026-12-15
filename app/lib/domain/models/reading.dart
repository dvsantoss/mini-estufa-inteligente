import '../../data/services/reading_contract.dart';
import 'greenhouse_mode.dart';

class Reading {
  const Reading({
    required this.temperature,
    required this.airHumidity,
    required this.soilMoisture,
    required this.luminosity,
    required this.isPumpOn,
    required this.isCoolerOn,
    required this.isWindowOpen,
    required this.windowAngle,
    required this.quickIrrigation,
    required this.maxVentilation,
    required this.ecoMode,
    required this.mode,
    required this.isSafetyOn,
    required this.alert,
    required this.createdAt,
  });

  // Colunas sem valor no banco viram null
  factory Reading.fromMap(Map<String, dynamic> data) {
    final window = data[ReadingContract.windowColumn] as String?;
    final createdAt = data[ReadingContract.createdAtColumn] as String?;

    return Reading(
      temperature: (data[ReadingContract.temperatureColumn] as num?)
          ?.toDouble(),
      airHumidity: (data[ReadingContract.airHumidityColumn] as num?)
          ?.toDouble(),
      soilMoisture: (data[ReadingContract.soilMoistureColumn] as num?)?.toInt(),
      luminosity: (data[ReadingContract.luminosityColumn] as num?)?.toInt(),
      isPumpOn: data[ReadingContract.pumpColumn] as bool?,
      isCoolerOn: data[ReadingContract.coolerColumn] as bool?,
      isWindowOpen: window == null
          ? null
          : window == ReadingContract.windowOpenValue,
      windowAngle: (data[ReadingContract.windowAngleColumn] as num?)?.toInt(),
      quickIrrigation: data[ReadingContract.quickIrrigationColumn] as bool?,
      maxVentilation: data[ReadingContract.maxVentilationColumn] as bool?,
      ecoMode: data[ReadingContract.ecoModeColumn] as bool?,
      mode: GreenhouseMode.fromText(
        data[ReadingContract.modeColumn] as String?,
      ),
      isSafetyOn: data[ReadingContract.safetyColumn] as bool?,
      alert: data[ReadingContract.alertColumn] as String?,
      createdAt: createdAt == null ? null : DateTime.tryParse(createdAt),
    );
  }

  final double? temperature;
  final double? airHumidity;
  final int? soilMoisture;
  final int? luminosity;
  final bool? isPumpOn;
  final bool? isCoolerOn;
  final bool? isWindowOpen;
  final int? windowAngle;
  final bool? quickIrrigation;
  final bool? maxVentilation;
  final bool? ecoMode;
  final GreenhouseMode? mode;
  final bool? isSafetyOn;
  final String? alert;
  final DateTime? createdAt;

  String? get alertMessage => switch (alert) {
    'falha_dht' => 'Falha no sensor de temperatura e umidade do ar (DHT).',
    'falha_solo' =>
      'Falha no sensor de umidade do solo. Irrigação automática suspensa.',
    'falha_dht_solo' => 'Falha nos sensores DHT e de umidade do solo. Irrigação automática suspensa.',
    null => null,
    _ => 'Falha de sensor: $alert',
  };
}
