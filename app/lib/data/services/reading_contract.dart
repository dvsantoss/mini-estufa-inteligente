abstract final class ReadingContract {
  static const table = 'leituras';
  static const idColumn = 'id';
  static const createdAtColumn = 'created_at';
  static const temperatureColumn = 'temperatura';
  static const airHumidityColumn = 'umidadeAr';
  static const soilMoistureColumn = 'umidadeSolo';
  static const luminosityColumn = 'luminosidade';
  static const pumpColumn = 'bomba';
  static const coolerColumn = 'cooler';
  static const windowColumn = 'janela';
  static const windowAngleColumn = 'anguloJanela';
  static const quickIrrigationColumn = 'irrigacaoRapida';
  static const maxVentilationColumn = 'ventilacaoMaxima';
  static const ecoModeColumn = 'modoEconomico';
  static const modeColumn = 'modo';
  static const safetyColumn = 'seguranca';
  static const alertColumn = 'alerta';

  static const windowOpenValue = 'aberta';
}
