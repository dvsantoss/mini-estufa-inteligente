import 'package:estufa/ui/auth/greeting.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  DateTime at(int hour, [int minute = 0]) =>
      DateTime(2026, 12, 15, hour, minute);

  test('muda a saudação nas fronteiras do dia', () {
    expect(greetingFor(at(4, 59)), 'boa noite,');
    expect(greetingFor(at(5)), 'bom dia,');
    expect(greetingFor(at(11, 59)), 'bom dia,');
    expect(greetingFor(at(12)), 'boa tarde,');
    expect(greetingFor(at(17, 59)), 'boa tarde,');
    expect(greetingFor(at(18)), 'boa noite,');
    expect(greetingFor(at(0)), 'boa noite,');
  });
}
