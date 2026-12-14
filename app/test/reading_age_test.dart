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
}
