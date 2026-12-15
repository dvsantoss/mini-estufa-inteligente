import 'package:flutter/foundation.dart';

import '../../data/repositories/command_repository.dart';
import '../../data/repositories/config_repository.dart';
import '../../data/repositories/reading_repository.dart';
import '../../domain/models/config.dart';
import '../../domain/models/greenhouse_command.dart';
import '../../domain/models/growth_profile.dart';
import '../core/latest_reading_state.dart';

/// Tela Ajustes: limites da automação, atalhos de comando e estado da estufa.
class ConfigViewModel extends ChangeNotifier with LatestReadingState {
  ConfigViewModel(
    this._configRepository,
    this._commandRepository,
    this._readingRepository,
  );

  final ConfigRepository _configRepository;
  final CommandRepository _commandRepository;
  final ReadingRepository _readingRepository;

  // Passo do slider de temperatura (meio grau)
  static const temperatureStep = 0.5;

  int soilMoistureMin = 35;
  double temperatureMax = 28;
  String profile = 'Personalizado';

  // Última config gravada no banco, para comparar com o rascunho da tela
  Config saved = Config.fromMap(const {});

  bool get hasChanges =>
      soilMoistureMin != saved.soilMoistureMin ||
      temperatureMax != saved.temperatureMax ||
      profile != saved.profile;

  bool isLoading = true;
  bool isSaving = false;
  bool isSending = false;
  String? error;
  String? lastError;

  void start() {
    watchReadings(_readingRepository);
    load();
  }

  Future<void> load() async {
    isLoading = true;
    notifyListeners();

    try {
      final config = await _configRepository.fetch();
      if (config != null) {
        saved = config;
        soilMoistureMin = config.soilMoistureMin;
        temperatureMax = config.temperatureMax;
        profile = config.profile;
      }
      error = null;
    } catch (_) {
      error = 'Não foi possível carregar os limites.';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  void setSoilMoistureMin(double value) {
    soilMoistureMin = value.round();
    profile = _profileFor();
    notifyListeners();
  }

  void setTemperatureMax(double value) {
    temperatureMax = (value / temperatureStep).round() * temperatureStep;
    profile = _profileFor();
    notifyListeners();
  }

  void selectProfile(GrowthProfile preset) {
    soilMoistureMin = preset.soilMoistureMin;
    temperatureMax = preset.temperatureMax;
    profile = preset.label;
    notifyListeners();
  }

  // Mantém os valores atuais, só marca como "Personalizado".
  void markCustom() {
    profile = 'Personalizado';
    notifyListeners();
  }

  String _profileFor() {
    for (final preset in GrowthProfile.values) {
      if (preset.soilMoistureMin == soilMoistureMin &&
          preset.temperatureMax == temperatureMax) {
        return preset.label;
      }
    }
    return 'Personalizado';
  }

  // O enunciado pede que aplicar o perfil coloque a estufa no automático
  Future<void> save() async {
    if (isSaving) return;
    isSaving = true;
    lastError = null;
    notifyListeners();

    final draft = Config(
      soilMoistureMin: soilMoistureMin,
      temperatureMax: temperatureMax,
      profile: profile,
    );

    try {
      await _configRepository.save(draft);
      saved = draft;
    } catch (_) {
      lastError = 'Não foi possível salvar os limites.';
      isSaving = false;
      notifyListeners();
      return;
    }

    try {
      await _commandRepository.send(GreenhouseCommand.auto);
    } catch (_) {
      lastError =
          'Limites salvos, mas não foi possível ligar o modo AUTO. '
          'Verifique a conexão.';
    } finally {
      isSaving = false;
      notifyListeners();
    }
  }

  Future<void> send(GreenhouseCommand command) async {
    // Toque duplo enquanto envia não gera comando repetido na fila
    if (isSending) return;
    isSending = true;
    lastError = null;
    notifyListeners();

    try {
      await _commandRepository.send(command);
    } catch (_) {
      lastError = 'Não foi possível enviar o comando. Verifique a conexão.';
    } finally {
      isSending = false;
      notifyListeners();
    }
  }
}
