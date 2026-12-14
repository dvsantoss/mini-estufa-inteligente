import 'package:estufa/domain/models/command_entry.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('mapeia os campos da tabela comandos', () {
    final entry = CommandEntry.fromMap({
      'id': 12,
      'comando': 'BOMBA ON',
      'executado': true,
      'created_at': '2026-12-14T12:00:00.000Z',
    });

    expect(entry.command, 'BOMBA ON');
    expect(entry.isExecuted, isTrue);
    expect(entry.createdAt, DateTime.parse('2026-12-14T12:00:00.000Z'));
  });

  test('trata executado ausente como pendente', () {
    final entry = CommandEntry.fromMap({'comando': 'STATUS'});

    expect(entry.command, 'STATUS');
    expect(entry.isExecuted, isFalse);
    expect(entry.createdAt, isNull);
  });
}
