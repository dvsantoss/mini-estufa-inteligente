import 'package:estufa/domain/models/greenhouse_mode.dart';
import 'package:estufa/domain/models/reading.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('maps every field sent by the ESP32', () {
    final reading = Reading.fromMap({
      'id': 1,
      'created_at': '2026-12-13T14:30:00+00:00',
      'temperatura': 27,
      'umidadeAr': 63.5,
      'umidadeSolo': 41,
      'luminosidade': 80,
      'bomba': true,
      'cooler': false,
      'janela': 'fechada',
      'anguloJanela': 90,
      'irrigacaoRapida': false,
      'ventilacaoMaxima': true,
      'modoEconomico': false,
      'modo': 'MANUAL',
      'seguranca': true,
      'alerta': null,
    });

    expect(reading.temperature, 27.0);
    expect(reading.airHumidity, 63.5);
    expect(reading.soilMoisture, 41);
    expect(reading.luminosity, 80);
    expect(reading.isPumpOn, isTrue);
    expect(reading.isCoolerOn, isFalse);
    expect(reading.isWindowOpen, isFalse);
    expect(reading.windowAngle, 90);
    expect(reading.quickIrrigation, isFalse);
    expect(reading.maxVentilation, isTrue);
    expect(reading.ecoMode, isFalse);
    expect(reading.mode, GreenhouseMode.manual);
    expect(reading.isSafetyOn, isTrue);
    expect(reading.alertMessage, isNull);
    expect(reading.createdAt, DateTime.utc(2026, 12, 13, 14, 30));
  });

  test('maps open window and AUTO mode', () {
    final reading = Reading.fromMap({'janela': 'aberta', 'modo': 'AUTO'});

    expect(reading.isWindowOpen, isTrue);
    expect(reading.mode, GreenhouseMode.auto);
  });

  test('accepts nullable columns from the database schema', () {
    final reading = Reading.fromMap({
      'created_at': null,
      'temperatura': null,
      'umidadeAr': null,
      'umidadeSolo': null,
      'luminosidade': null,
      'bomba': null,
      'cooler': null,
      'janela': null,
      'anguloJanela': null,
      'irrigacaoRapida': null,
      'ventilacaoMaxima': null,
      'modoEconomico': null,
      'modo': null,
      'seguranca': null,
      'alerta': null,
    });

    expect(reading.temperature, isNull);
    expect(reading.airHumidity, isNull);
    expect(reading.soilMoisture, isNull);
    expect(reading.luminosity, isNull);
    expect(reading.isPumpOn, isNull);
    expect(reading.isCoolerOn, isNull);
    expect(reading.isWindowOpen, isNull);
    expect(reading.windowAngle, isNull);
    expect(reading.quickIrrigation, isNull);
    expect(reading.maxVentilation, isNull);
    expect(reading.ecoMode, isNull);
    expect(reading.mode, isNull);
    expect(reading.isSafetyOn, isNull);
    expect(reading.alertMessage, isNull);
    expect(reading.createdAt, isNull);
  });

  test('ignores an unknown mode', () {
    expect(Reading.fromMap({'modo': 'TURBO'}).mode, isNull);
  });

  test('maps simultaneous sensor failures and missing measurements', () {
    final reading = Reading.fromMap({
      'alerta': 'falha_dht_solo',
      'temperatura': null,
      'umidadeAr': null,
      'umidadeSolo': null,
    });

    expect(reading.alertMessage, contains('sensores DHT e de umidade do solo'));
    expect(reading.temperature, isNull);
    expect(reading.airHumidity, isNull);
    expect(reading.soilMoisture, isNull);
  });
}
