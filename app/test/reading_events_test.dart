import 'package:estufa/domain/models/reading.dart';
import 'package:estufa/ui/history/reading_events.dart';
import 'package:flutter_test/flutter_test.dart';

Reading _reading(
  int minute, {
  bool? pump,
  bool? cooler,
  String? window,
  String? mode,
  double? temperature,
  int? soil,
}) => Reading.fromMap({
  'created_at': DateTime(2026, 12, 15, 14, minute).toUtc().toIso8601String(),
  'bomba': ?pump,
  'cooler': ?cooler,
  'janela': ?window,
  'modo': ?mode,
  'temperatura': ?temperature,
  'umidadeSolo': ?soil,
});

List<String> _descriptions(List<Reading> readings) =>
    deriveEvents(readings).map((event) => event.description).toList();

void main() {
  group('deriveEvents', () {
    test('anota a bomba com a umidade do solo, mais nova primeiro', () {
      final events = deriveEvents([
        _reading(0, pump: false, soil: 36),
        _reading(2, pump: true, soil: 34),
        _reading(4, pump: true, soil: 50),
        _reading(9, pump: false, soil: 60),
      ]);

      expect(events.map((event) => event.description), [
        'Bomba desligou · solo 60%',
        'Bomba ligou · solo 34%',
      ]);
      expect(formatEventTime(events.last.time), '14:02');
    });

    test('cooler e janela juntos viram ventilação', () {
      expect(
        _descriptions([
          _reading(0, cooler: false, window: 'fechada', temperature: 27.9),
          _reading(1, cooler: true, window: 'aberta', temperature: 28.4),
          _reading(5, cooler: false, window: 'fechada', temperature: 26),
        ]),
        ['Ventilação desligou · 26 °C', 'Ventilação ligou · 28,4 °C'],
      );
    });

    test('cooler e janela separados geram anotações próprias', () {
      expect(
        _descriptions([
          _reading(0, cooler: false, window: 'fechada'),
          _reading(1, cooler: true, window: 'fechada'),
          _reading(2, cooler: true, window: 'aberta'),
        ]),
        ['Janela abriu', 'Cooler ligou'],
      );
    });

    test('anota a troca de modo', () {
      expect(
        _descriptions([_reading(0, mode: 'AUTO'), _reading(1, mode: 'MANUAL')]),
        ['Modo MANUAL'],
      );
    });

    test('estado desconhecido não gera anotação', () {
      expect(
        _descriptions([
          _reading(0, pump: true),
          _reading(1),
          _reading(2, pump: false),
        ]),
        isEmpty,
      );
      expect(_descriptions([_reading(0, pump: true)]), isEmpty);
    });
  });
}
