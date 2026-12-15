import 'package:supabase_flutter/supabase_flutter.dart';

import 'config_contract.dart';

class ConfigService {
  ConfigService(this._client);

  final SupabaseClient _client;

  // A config tem uma linha só (id = 1).
  Future<Map<String, dynamic>?> fetch() async {
    final rows = await _client
        .from(ConfigContract.table)
        .select()
        .eq(ConfigContract.idColumn, 1);
    return rows.isEmpty ? null : rows.first;
  }

  Future<void> update(Map<String, dynamic> row) => _client
      .from(ConfigContract.table)
      .update(row)
      .eq(ConfigContract.idColumn, 1);
}
