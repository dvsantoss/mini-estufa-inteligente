import 'package:flutter/foundation.dart';

import '../../data/repositories/config_repository.dart';
import '../../domain/models/config.dart';
import '../../domain/models/growth_profile.dart';

class ConfigViewModel extends ChangeNotifier {
  ConfigViewModel(this._configRepository);

  final ConfigRepository _configRepository;

  int soilMoistureMin = 35;
  double temperatureMax = 28;
  String profile = 'Personalizado';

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
    temperatureMax = value;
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

  Future<void> save() async {
    isSaving = true;
    lastError = null;
    notifyListeners();

    try {
      await _configRepository.save(
        Config(
          soilMoistureMin: soilMoistureMin,
          temperatureMax: temperatureMax,
          profile: profile,
        ),
      );
    } catch (_) {
      lastError = 'Não foi possível salvar os limites.';
    } finally {
      isSaving = false;
      notifyListeners();
    }
  }
}
