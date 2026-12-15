import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/repositories/config_repository.dart';
import '../../data/repositories/reading_repository.dart';
import '../../domain/models/config.dart';
import '../../domain/models/failures.dart';
import '../../domain/models/reading.dart';
import 'chart_summary.dart';
import 'history_metric.dart';
import 'history_range.dart';
import 'reading_events.dart';

class HistoryViewModel extends ChangeNotifier {
  HistoryViewModel(
    this._repository,
    this._configRepository, {
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final ReadingRepository _repository;
  final ConfigRepository _configRepository;
  final DateTime Function() _clock;
  StreamSubscription<Config>? _configSubscription;

  // Ao reabrir a aba, só busca de novo se os dados tiverem mais que isso
  static const staleAfter = Duration(minutes: 1);

  List<Reading> _readings = const [];
  DateTime? _loadedAt;

  HistoryMetric metric = HistoryMetric.temp;
  // Começa no recente: com a estufa recém-ligada, o de 24 h fica quase vazio
  HistoryRange range = HistoryRange.recent;
  ChartSummary? summary;
  List<ReadingEvent> events = const [];
  bool isLoading = false;
  String? error;

  // Limites gravados no banco, para as faixas do gráfico
  Config config = Config.fromMap(const {});

  bool get hasData => _loadedAt != null;

  // Só assina a config; as leituras carregam ao abrir a aba
  void start() {
    _configSubscription ??= _configRepository.watchSaved().listen((value) {
      config = value;
      notifyListeners();
    });
  }

  Future<void> load() async {
    if (isLoading) return;
    isLoading = true;
    notifyListeners();

    final now = _clock();
    try {
      // Busca a janela maior; a de minutos é um recorte dela
      _readings = await _repository.fetchSince(
        HistoryRange.day.windowStart(now),
      );
      _loadedAt = now;
      events = deriveEvents(_readings);
      _summarize();
      error = null;
    } on DataFailure catch (cause) {
      error = switch (cause.detail) {
        final detail? => 'Não foi possível carregar o histórico: $detail',
        null => 'Não foi possível carregar o histórico.',
      };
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

  void selectRange(HistoryRange value) {
    if (value == range) return;
    range = value;
    _summarize();
    notifyListeners();
  }

  void _summarize() {
    final loadedAt = _loadedAt;
    if (loadedAt == null) return;
    summary = ChartSummary.from(_readings, metric, range, loadedAt);
  }

  @override
  void dispose() {
    _configSubscription?.cancel();
    super.dispose();
  }
}
