import 'package:flutter/foundation.dart';

import '../../data/repositories/config_repository.dart';
import '../../domain/models/config.dart';
import '../../domain/models/growth_profile.dart';

class ConfigViewModel extends ChangeNotifier {
  ConfigViewModel(this._configRepository);

  final ConfigRepository _configRepository;

  // Passo do slider de temperatura (meio grau)
  static const temperatureStep = 0.5;

  int soilMoistureMin = 35;
  double temperatureMax = 28;
  String profile = 'Personalizado';

  // Última config gravada no banco; o dashboard usa esta, não o rascunho da tela
  Config saved = Config.fromMap(const {});

  bool get hasChanges =>
      soilMoistureMin != saved.soilMoistureMin ||
      temperatureMax != saved.temperatureMax ||
      profile != saved.profile;

  bool isLoading = true;
  bool isSaving = false;
  String? error;
  String? lastError;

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

  // Devolve se gravou, para a tela só mandar AUTO depois de salvar
  Future<bool> save() async {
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
      return true;
    } catch (_) {
      lastError = 'Não foi possível salvar os limites.';
      return false;
    } finally {
      isSaving = false;
      notifyListeners();
    }
  }
}
