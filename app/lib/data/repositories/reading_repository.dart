import '../../domain/models/reading.dart';
import '../services/reading_contract.dart';
import '../services/reading_service.dart';

class ReadingRepository {
  ReadingRepository(this._service);

  final ReadingService _service;

  Stream<Reading?> watchLatest() => _service.watchLatest().map(
    (rows) => rows.isEmpty ? null : parse(rows.first),
  );

  static Reading parse(Map<String, dynamic> data) => Reading(
    temperature: (data[ReadingContract.temperatureColumn] as num?)?.toDouble(),
    airHumidity: (data[ReadingContract.airHumidityColumn] as num?)?.toDouble(),
    soilMoisture: (data[ReadingContract.soilMoistureColumn] as num?)?.toInt(),
    luminosity: (data[ReadingContract.luminosityColumn] as num?)?.toInt(),
  );
}
