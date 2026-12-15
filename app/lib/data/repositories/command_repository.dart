import '../../domain/models/command_entry.dart';
import '../../domain/models/greenhouse_command.dart';
import '../services/command_contract.dart';
import '../services/command_service.dart';

class CommandRepository {
  CommandRepository(this._service);

  final CommandService _service;

  Future<void> send(GreenhouseCommand command) =>
      _service.insert(toMap(command));

  // A janela tem ângulo variável (0..180), por isso um comando dinâmico.
  Future<void> sendWindow(int angle) => _service.insert(toWindowMap(angle));

  // Fila dos últimos comandos (mais recente primeiro).
  Stream<List<CommandEntry>> watchRecent({int limit = 4}) =>
      _service.watchRecent(limit: limit).map(
        (rows) => rows.map(CommandEntry.fromMap).toList(),
      );

  static Map<String, dynamic> toMap(GreenhouseCommand command) => {
    CommandContract.commandColumn: command.text,
  };

  static Map<String, dynamic> toWindowMap(int angle) => {
    CommandContract.commandColumn: 'JANELA $angle',
  };
}
