import 'package:supabase_flutter/supabase_flutter.dart';

import 'command_contract.dart';

class CommandService {
  CommandService(this._client);

  final SupabaseClient _client;

  // O ESP32 busca as linhas com executado = false (default da coluna)
  Future<void> insert(Map<String, dynamic> row) =>
      _client.from(CommandContract.table).insert(row);

  // Últimos comandos, para a fila da tela Controles.
  Stream<List<Map<String, dynamic>>> watchRecent({int limit = 4}) => _client
      .from(CommandContract.table)
      .stream(primaryKey: [CommandContract.idColumn])
      .order(CommandContract.idColumn, ascending: false)
      .limit(limit);
}
