import '../../data/services/config_contract.dart';

/// Histereses fixas no firmware (`HISTERESE_SOLO` e `HISTERESE_TEMP`).
/// Usadas só para exibir os limites derivados (parar irrigação/ventilação).
const soilHysteresis = 25;
const temperatureHysteresis = 2.0;

/// Linha única da tabela `config` (id = 1): limites editáveis da automação.
class Config {
  const Config({
    required this.soilMoistureMin,
    required this.temperatureMax,
    required this.profile,
  });

  factory Config.fromMap(Map<String, dynamic> data) => Config(
    soilMoistureMin:
        (data[ConfigContract.soilMoistureMinColumn] as num?)?.toInt() ?? 35,
    temperatureMax:
        (data[ConfigContract.temperatureMaxColumn] as num?)?.toDouble() ?? 28,
    profile: data[ConfigContract.profileColumn] as String? ?? 'Personalizado',
  );

  final int soilMoistureMin;
  final double temperatureMax;
  final String profile;

  // Limites derivados pela histerese (não são colunas, só exibição).
  int get soilMoistureMax => soilMoistureMin + soilHysteresis;
  double get temperatureMin => temperatureMax - temperatureHysteresis;
}
