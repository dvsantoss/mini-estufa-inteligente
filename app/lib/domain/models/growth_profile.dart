/// Perfis predefinidos de cultivo. Cada um fixa um par (umidade do solo
/// mínima, temperatura máxima) aplicado ao salvar no app.
///
/// Valores sensatos para começar — ajustar conforme o cultivo real.
enum GrowthProfile {
  hortalicas('Hortaliças', 45, 28),
  suculentas('Suculentas', 20, 32),
  mudas('Mudas', 55, 26);

  const GrowthProfile(this.label, this.soilMoistureMin, this.temperatureMax);

  final String label;
  final int soilMoistureMin;
  final double temperatureMax;

  static GrowthProfile? fromLabel(String? label) {
    for (final profile in values) {
      if (profile.label == label) return profile;
    }
    return null;
  }
}
