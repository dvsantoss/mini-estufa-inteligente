import 'package:supabase_flutter/supabase_flutter.dart';

import 'reading_contract.dart';

class ReadingService {
  ReadingService(this._client);

  final SupabaseClient _client;

  // Teto padrão de linhas por resposta do PostgREST
  static const _pageSize = 1000;

  // Só o que o histórico usa: 24 h de leituras passam de 8 mil linhas
  static final _historyColumns = [
    ReadingContract.createdAtColumn,
    ReadingContract.temperatureColumn,
    ReadingContract.airHumidityColumn,
    ReadingContract.soilMoistureColumn,
    ReadingContract.luminosityColumn,
    ReadingContract.pumpColumn,
    ReadingContract.coolerColumn,
    ReadingContract.windowColumn,
    ReadingContract.modeColumn,
  ].join(',');

  Stream<List<Map<String, dynamic>>> watchLatest() => _client
      .from(ReadingContract.table)
      .stream(primaryKey: [ReadingContract.idColumn])
      .order(ReadingContract.idColumn, ascending: false)
      .limit(1);

  /// Leituras desde [since], da mais antiga para a mais nova, buscadas em páginas.
  Future<List<Map<String, dynamic>>> fetchSince(DateTime since) async {
    final rows = <Map<String, dynamic>>[];

    while (true) {
      final page = await _client
          .from(ReadingContract.table)
          .select(_historyColumns)
          .gte(ReadingContract.createdAtColumn, since.toUtc().toIso8601String())
          .order(ReadingContract.idColumn, ascending: true)
          .range(rows.length, rows.length + _pageSize - 1);

      rows.addAll(page);
      if (page.length < _pageSize) return rows;
    }
  }
}
