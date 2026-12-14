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
    required this.mode,
    required this.isSafetyOn,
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
      mode: GreenhouseMode.fromText(
        data[ReadingContract.modeColumn] as String?,
      ),
      isSafetyOn: data[ReadingContract.safetyColumn] as bool?,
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
  final GreenhouseMode? mode;
  final bool? isSafetyOn;
  final DateTime? createdAt;
}
