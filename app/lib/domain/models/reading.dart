class Reading {
  const Reading({
    required this.temperature,
    required this.airHumidity,
    required this.soilMoisture,
    required this.luminosity,
  });

  final double? temperature;
  final double? airHumidity;
  final int? soilMoisture;
  final int? luminosity;
}
