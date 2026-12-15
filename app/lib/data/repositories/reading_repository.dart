import '../../domain/models/reading.dart';
import '../services/reading_service.dart';

class ReadingRepository {
  ReadingRepository(this._service);

  final ReadingService _service;

  Stream<Reading?> watchLatest() => _service.watchLatest().map(
    (rows) => rows.isEmpty ? null : Reading.fromMap(rows.first),
  );

  Future<List<Reading>> fetchSince(DateTime since) async {
    final rows = await _service.fetchSince(since);
    return rows.map(Reading.fromMap).toList();
  }
}
