import '../../domain/models/config.dart';
import '../services/config_contract.dart';
import '../services/config_service.dart';

class ConfigRepository {
  ConfigRepository(this._service);

  final ConfigService _service;

  Future<Config?> fetch() async {
    final row = await _service.fetch();
    return row == null ? null : Config.fromMap(row);
  }

  Future<void> save(Config config) => _service.update({
    ConfigContract.soilMoistureMinColumn: config.soilMoistureMin,
    ConfigContract.temperatureMaxColumn: config.temperatureMax,
    ConfigContract.profileColumn: config.profile,
  });
}
