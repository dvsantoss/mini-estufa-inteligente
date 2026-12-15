import 'package:estufa/domain/models/config.dart';
import 'package:estufa/domain/models/reading.dart';
import 'package:estufa/ui/greenhouse/sensor_tab.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const succulents = Config(
    soilMoistureMin: 20,
    temperatureMax: 32,
    profile: 'Suculentas',
  );

  final reading = Reading.fromMap({
    'temperatura': 25.34,
    'umidadeAr': 61.6,
    'umidadeSolo': 42,
    'luminosidade': 30,
    'bomba': true,
    'cooler': false,
    'janela': 'fechada',
    'seguranca': false,
    'ventilacaoMaxima': true,
  });

  group('SensorTab', () {
    test('formata o valor grande com vírgula e unidade', () {
      expect(SensorTab.temp.format(reading), '25,3°');
      expect(SensorTab.ar.format(reading), '62%');
      expect(SensorTab.solo.format(reading), '42%');
    });

    test('mostra traço quando o sensor não mandou valor', () {
      expect(SensorTab.temp.format(Reading.fromMap({})), '—');
    });

    test('zona de temperatura e solo segue a config salva', () {
      expect(SensorTab.temp.zone(succulents), (min: 30.0, max: 32.0));
      expect(SensorTab.solo.zone(succulents), (min: 20.0, max: 45.0));
      expect(SensorTab.temp.zoneText(succulents), 'ZONA 30–32 °C · HISTERESE');
      expect(SensorTab.solo.zoneText(succulents), 'IRRIGA 20% → PARA 45%');
    });

    test('ar e luz têm referência fixa', () {
      expect(SensorTab.ar.zone(succulents), (min: 50.0, max: 70.0));
      expect(SensorTab.luz.zoneText(succulents), 'REFERÊNCIA 40–90%');
    });

    test('linhas de estado vêm da leitura e da config', () {
      expect(
        SensorTab.temp.rows(
          reading,
          succulents,
          sendInterval: const Duration(seconds: 10),
        ),
        ['Cooler desligado', 'Janela fechada', 'Liga em 32 °C'],
      );
      expect(
        SensorTab.solo.rows(
          reading,
          succulents,
          sendInterval: const Duration(seconds: 10),
        ),
        ['Bomba ligada', 'Segurança off', 'Sem tempo máximo'],
      );
      expect(
        SensorTab.ar
            .rows(
              reading,
              succulents,
              sendInterval: const Duration(seconds: 30),
            )
            .first,
        'Leitura a cada 30 s',
      );
      expect(
        SensorTab.luz
            .rows(
              reading,
              succulents,
              sendInterval: const Duration(seconds: 10),
            )
            .first,
        'Pouca luz',
      );
    });

    test('funções especiais refletem o estado da leitura', () {
      expect(SensorTab.temp.specials(reading), [
        (label: 'Ventilação máx.', active: true),
        (label: 'Modo econômico', active: false),
      ]);
      expect(SensorTab.ar.specials(reading), isEmpty);
    });
  });
}
