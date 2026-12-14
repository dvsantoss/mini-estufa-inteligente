import '../../data/services/command_contract.dart';

/// Um comando na fila da tabela `comandos`.
class CommandEntry {
  const CommandEntry({
    required this.command,
    required this.isExecuted,
    this.createdAt,
  });

  factory CommandEntry.fromMap(Map<String, dynamic> data) {
    final createdAt = data[CommandContract.createdAtColumn] as String?;
    return CommandEntry(
      command: data[CommandContract.commandColumn] as String? ?? '',
      isExecuted: data[CommandContract.executedColumn] as bool? ?? false,
      createdAt: createdAt == null ? null : DateTime.tryParse(createdAt),
    );
  }

  final String command;
  final bool isExecuted;
  final DateTime? createdAt;
}
