import '../../domain/models/greenhouse_command.dart';
import '../services/command_contract.dart';
import '../services/command_service.dart';

class CommandRepository {
  CommandRepository(this._service);

  final CommandService _service;

  Future<void> send(GreenhouseCommand command) =>
      _service.insert(toMap(command));

  static Map<String, dynamic> toMap(GreenhouseCommand command) => {
    CommandContract.commandColumn: command.text,
  };
}
