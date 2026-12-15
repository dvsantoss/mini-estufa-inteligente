import 'dart:async';

import '../../domain/models/config.dart';
import '../services/config_contract.dart';
import '../services/config_service.dart';
import 'data_errors.dart';

/// Fonte única da config gravada no banco (o rascunho da tela fica no view model).
class ConfigRepository {
  ConfigRepository(this._service);

  final ConfigService _service;

  final _savedController = StreamController<Config>.broadcast();
  Config? _saved;

  /// Emite a config já conhecida (se houver) e a cada busca ou gravação.
  Stream<Config> watchSaved() => Stream.multi((listener) {
    if (_saved case final saved?) listener.add(saved);
    final subscription = _savedController.stream.listen(
      listener.add,
      onError: listener.addError,
    );
    listener.onCancel = subscription.cancel;
  });

  Future<Config?> fetch() => guardData(() async {
    final row = await _service.fetch();
    if (row == null) return null;
    final config = Config.fromMap(row);
    _publish(config);
    return config;
  });

  Future<void> save(Config config) => guardData(() async {
    await _service.update({
      ConfigContract.soilMoistureMinColumn: config.soilMoistureMin,
      ConfigContract.temperatureMaxColumn: config.temperatureMax,
      ConfigContract.profileColumn: config.profile,
    });
    _publish(config);
  });

  void _publish(Config config) {
    _saved = config;
    _savedController.add(config);
  }
}
