import 'package:estufa/ui/controls/window_position.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('conversão % ↔ graus', () {
    test('converte porcentagem em ângulo do servo', () {
      expect(percentToAngle(0), 0);
      expect(percentToAngle(50), 90);
      expect(percentToAngle(100), 180);
      expect(percentToAngle(33.3), 60);
    });

    test('converte ângulo em porcentagem', () {
      expect(angleToPercent(90), 50);
      expect(angleToPercent(180), 100);
    });

    test('limita valores fora da faixa', () {
      expect(percentToAngle(150), 180);
      expect(angleToPercent(-10), 0);
    });
  });

  group('PendingWindowAngle', () {
    final sentAt = DateTime(2026, 12, 14, 12);
    final pending = PendingWindowAngle(90, sentAt);

    test('continua pendente enquanto a leitura mostra o ângulo antigo', () {
      expect(
        pending.isSettled(0, sentAt.add(const Duration(seconds: 12))),
        isFalse,
      );
    });

    test('resolve quando a leitura confirma o ângulo enviado', () {
      expect(
        pending.isSettled(90, sentAt.add(const Duration(seconds: 12))),
        isTrue,
      );
    });

    test('desiste depois do tempo limite', () {
      expect(
        pending.isSettled(
          0,
          sentAt.add(PendingWindowAngle.timeout + const Duration(seconds: 1)),
        ),
        isTrue,
      );
    });
  });
}
