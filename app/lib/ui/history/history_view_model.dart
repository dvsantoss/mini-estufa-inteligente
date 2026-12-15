import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/repositories/reading_repository.dart';
import '../../domain/models/reading.dart';
import 'history_metric.dart';
import 'hourly_summary.dart';
import 'reading_events.dart';

class HistoryViewModel extends ChangeNotifier {
  HistoryViewModel(this._repository, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final ReadingRepository _repository;
  final DateTime Function() _clock;

  // Ao reabrir a aba, só busca de novo se os dados tiverem mais que isso
  static const staleAfter = Duration(minutes: 1);

  List<Reading> _readings = const [];
  DateTime? _loadedAt;

  HistoryMetric metric = HistoryMetric.temp;
  HourlySummary? summary;
  List<ReadingEvent> events = const [];
  bool isLoading = false;
  String? error;

  bool get hasData => _loadedAt != null;

  Future<void> load() async {
    if (isLoading) return;
    isLoading = true;
    notifyListeners();

    final now = _clock();
    try {
      _readings = await _repository.fetchSince(historyWindowStart(now));
      _loadedAt = now;
      events = deriveEvents(_readings);
      _summarize();
      error = null;
    } on PostgrestException catch (cause) {
      error = 'Não foi possível carregar o histórico: ${cause.message}';
    } catch (_) {
      error = 'Não foi possível carregar o histórico.';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadIfStale() async {
    final loadedAt = _loadedAt;
    if (loadedAt == null || _clock().difference(loadedAt) > staleAfter) {
      await load();
    }
  }

  void selectMetric(HistoryMetric value) {
    if (value == metric) return;
    metric = value;
    _summarize();
    notifyListeners();
  }

  void _summarize() {
    final loadedAt = _loadedAt;
    if (loadedAt == null) return;
    summary = HourlySummary.from(_readings, metric, loadedAt);
  }
}
