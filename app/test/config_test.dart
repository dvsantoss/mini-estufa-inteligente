import 'package:estufa/domain/models/config.dart';
import 'package:estufa/domain/models/growth_profile.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Config', () {
    test('mapeia as colunas da tabela config', () {
      final config = Config.fromMap({
        'limiteUmidadeSoloMin': 40,
        'limiteTemperaturaMax': 30,
        'perfil': 'Hortaliças',
      });

      expect(config.soilMoistureMin, 40);
      expect(config.temperatureMax, 30);
      expect(config.profile, 'Hortaliças');
    });

    test('usa os padrões quando a coluna está ausente', () {
      final config = Config.fromMap({});

      expect(config.soilMoistureMin, 35);
      expect(config.temperatureMax, 28);
      expect(config.profile, 'Personalizado');
    });

    test('deriva os limites de parada pela histerese', () {
      const config = Config(
        soilMoistureMin: 40,
        temperatureMax: 30,
        profile: 'Personalizado',
      );

      expect(config.soilMoistureMax, 40 + soilHysteresis);
      expect(config.temperatureMin, closeTo(30 - temperatureHysteresis, 0.001));
    });
  });

  group('GrowthProfile', () {
    test('encontra o perfil pelo rótulo', () {
      expect(GrowthProfile.fromLabel('Mudas'), GrowthProfile.mudas);
      expect(GrowthProfile.fromLabel('Hortaliças'), GrowthProfile.hortalicas);
      expect(GrowthProfile.fromLabel('Suculentas'), GrowthProfile.suculentas);
    });

    test('retorna null para um rótulo desconhecido', () {
      expect(GrowthProfile.fromLabel('Cactos'), isNull);
      expect(GrowthProfile.fromLabel(null), isNull);
    });
  });
}
