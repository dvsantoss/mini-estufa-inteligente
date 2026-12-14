import 'package:estufa/data/repositories/command_repository.dart';
import 'package:estufa/domain/models/greenhouse_command.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('each command matches the text accepted by the firmware', () {
    final texts = {
      for (final command in GreenhouseCommand.values) command: command.text,
    };

    expect(texts, {
      GreenhouseCommand.auto: 'AUTO',
      GreenhouseCommand.manual: 'MANUAL',
      GreenhouseCommand.safetyOn: 'SEC ON',
      GreenhouseCommand.safetyOff: 'SEC OFF',
      GreenhouseCommand.pumpOn: 'BOMBA ON',
      GreenhouseCommand.pumpOff: 'BOMBA OFF',
      GreenhouseCommand.ventilationOn: 'VENT ON',
      GreenhouseCommand.ventilationOff: 'VENT OFF',
      GreenhouseCommand.status: 'STATUS',
    });
  });

  test('builds the row inserted into comandos', () {
    expect(CommandRepository.toMap(GreenhouseCommand.pumpOn), {
      'comando': 'BOMBA ON',
    });
  });
}
