import 'dart:async';

import '../../domain/models/reading.dart';
import '../services/reading_service.dart';
import 'data_errors.dart';

/// Fonte única da leitura atual: as telas assinam aqui, não umas nas outras.
class ReadingRepository {
  ReadingRepository(this._service);

  final ReadingService _service;

  // Um só canal do Realtime, aberto no primeiro ouvinte e fechado no último
  late final _latestController = StreamController<Reading?>.broadcast(
    onListen: _startLatest,
    onCancel: _stopLatest,
  );
  StreamSubscription<List<Map<String, dynamic>>>? _latestSubscription;
  Reading? _latest;
  bool _hasLatest = false;

  /// Última leitura recebida; null se ainda não chegou ou se não há nenhuma.
  Reading? get latest => _latest;

  /// Emite a última leitura já conhecida (se houver) e as próximas.
  Stream<Reading?> watchLatest() => Stream.multi((listener) {
    if (_hasLatest) listener.add(_latest);
    final subscription = _latestController.stream.listen(
      listener.add,
      onError: listener.addError,
    );
    listener.onCancel = subscription.cancel;
  });

  Future<List<Reading>> fetchSince(DateTime since) => guardData(() async {
    final rows = await _service.fetchSince(since);
    return rows.map(Reading.fromMap).toList();
  });

  void _startLatest() {
    _latestSubscription = _service.watchLatest().listen(
      (rows) {
        _latest = rows.isEmpty ? null : Reading.fromMap(rows.first);
        _hasLatest = true;
        _latestController.add(_latest);
      },
      onError: (Object error, StackTrace stackTrace) =>
          _latestController.addError(toDataFailure(error), stackTrace),
    );
  }

  // Sem ouvintes (ex.: logout) a leitura guardada é descartada
  void _stopLatest() {
    _latestSubscription?.cancel();
    _latestSubscription = null;
    _latest = null;
    _hasLatest = false;
  }
}
