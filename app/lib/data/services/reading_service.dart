import 'package:supabase_flutter/supabase_flutter.dart';

import 'reading_contract.dart';

class ReadingService {
  ReadingService(this._client);

  final SupabaseClient _client;

  Stream<List<Map<String, dynamic>>> watchLatest() => _client
      .from(ReadingContract.table)
      .stream(primaryKey: [ReadingContract.idColumn])
      .order(ReadingContract.idColumn, ascending: false)
      .limit(1);
}
