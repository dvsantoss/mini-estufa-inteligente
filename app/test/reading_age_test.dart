import 'package:flutter_test/flutter_test.dart';
import 'package:estufa/ui/greenhouse/reading_age.dart';

void main() {
  final now = DateTime(2026, 12, 14, 12, 0, 0);

  group('formatReadingAge', () {
    test('retorna vazio quando não há data', () {
      expect(formatReadingAge(null, now), '');
    });

    test('trata relógio adiantado como agora', () {
      expect(
        formatReadingAge(now.add(const Duration(seconds: 5)), now),
        'agora',
      );
    });

    test('segundos', () {
      expect(
        formatReadingAge(now.subtract(const Duration(seconds: 1)), now),
        'há 1 s',
      );
      expect(
        formatReadingAge(now.subtract(const Duration(seconds: 42)), now),
        'há 42 s',
      );
    });

    test('minutos', () {
      expect(
        formatReadingAge(now.subtract(const Duration(minutes: 1)), now),
        'há 1 min',
      );
      expect(
        formatReadingAge(now.subtract(const Duration(minutes: 5)), now),
        'há 5 min',
      );
    });

    test('horas', () {
      expect(
        formatReadingAge(now.subtract(const Duration(hours: 2)), now),
        'há 2 h',
      );
    });
  });

  group('isStale', () {
    test('sem data é considerado sem sinal', () {
      expect(isStale(null, now), isTrue);
    });

    test('leitura recente não está sem sinal', () {
      expect(
        isStale(now.subtract(const Duration(seconds: 10)), now),
        isFalse,
      );
    });

    test('acima do limiar está sem sinal', () {
      expect(
        isStale(
          now.subtract(offlineThreshold + const Duration(seconds: 1)),
          now,
        ),
        isTrue,
      );
    });

    test('em ECO, 40 s sem leitura ainda é normal (envio a cada 30 s)', () {
      final createdAt = now.subtract(const Duration(seconds: 40));
      expect(
        isStale(createdAt, now, threshold: offlineThresholdFor(ecoMode: true)),
        isFalse,
      );
      expect(
        isStale(createdAt, now, threshold: offlineThresholdFor(ecoMode: false)),
        isTrue,
      );
    });

    test('intervalo de envio acompanha o modo econômico', () {
      expect(sendIntervalFor(ecoMode: false), const Duration(seconds: 10));
      expect(sendIntervalFor(ecoMode: true), const Duration(seconds: 30));
    });

    test('exatamente no limiar ainda não está sem sinal', () {
      expect(
        isStale(now.subtract(offlineThreshold), now),
        isFalse,
      );
    });

    test('respeita um limiar customizado', () {
      expect(
        isStale(
          now.subtract(const Duration(minutes: 5)),
          now,
          threshold: const Duration(minutes: 10),
        ),
        isFalse,
      );
    });
  });
}
