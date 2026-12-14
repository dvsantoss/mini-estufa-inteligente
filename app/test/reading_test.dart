import 'package:estufa/data/repositories/reading_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('converts sensor values from Supabase numeric types', () {
    final reading = ReadingRepository.parse({
      'temperatura': 27,
      'umidadeAr': 63.5,
      'umidadeSolo': 41,
      'luminosidade': 80,
    });

    expect(reading.temperature, 27.0);
    expect(reading.airHumidity, 63.5);
    expect(reading.soilMoisture, 41);
    expect(reading.luminosity, 80);
  });

  test('accepts nullable sensor columns from the database schema', () {
    final reading = ReadingRepository.parse({
      'temperatura': null,
      'umidadeAr': null,
      'umidadeSolo': null,
      'luminosidade': null,
    });

    expect(reading.temperature, isNull);
    expect(reading.airHumidity, isNull);
    expect(reading.soilMoisture, isNull);
    expect(reading.luminosity, isNull);
  });
}
