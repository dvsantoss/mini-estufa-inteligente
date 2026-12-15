import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/repositories/reading_repository.dart';
import '../../domain/models/reading.dart';
import 'reading_age.dart';

class DashboardViewModel extends ChangeNotifier {
  DashboardViewModel(this._repository);

  final ReadingRepository _repository;
  StreamSubscription<Reading?>? _subscription;
  Timer? _ticker;

  Reading? reading;
  bool isLoading = true;
  String? error;

  /// Estufa sem sinal: última leitura antiga demais.
  bool get isOffline {
    final current = reading;
    if (current == null) return false;
    return isStale(
      current.createdAt,
      DateTime.now(),
      threshold: offlineThresholdFor(ecoMode: current.ecoMode ?? false),
    );
  }

  Duration get sendInterval =>
      sendIntervalFor(ecoMode: reading?.ecoMode ?? false);

  void start() {
    if (_subscription != null) return;

    _subscription = _repository.watchLatest().listen(
      (value) {
        reading = value;
        isLoading = false;
        error = null;
        notifyListeners();
      },
      onError: (Object cause) {
        isLoading = false;
        error = cause is PostgrestException
            ? 'Não foi possível carregar as leituras: ${cause.message}'
            : 'Não foi possível carregar as leituras.';
        notifyListeners();
      },
    );

    // Reavalia "há X s" a cada segundo, mesmo sem leitura nova.
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (reading != null) notifyListeners();
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _ticker?.cancel();
    super.dispose();
  }
}
