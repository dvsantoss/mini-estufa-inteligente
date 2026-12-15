import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/repositories/reading_repository.dart';
import '../../domain/models/failures.dart';
import '../../domain/models/reading.dart';
import '../greenhouse/reading_age.dart';

/// Leitura atual da estufa para os view models que mostram sinal e estado.
///
/// Cada view model assina o [ReadingRepository]; a leitura não passa de um
/// view model para outro.
mixin LatestReadingState on ChangeNotifier {
  StreamSubscription<Reading?>? _readingSubscription;
  Timer? _readingTicker;

  Reading? reading;
  bool isReadingLoading = true;
  String? readingError;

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

  void watchReadings(ReadingRepository repository) {
    if (_readingSubscription != null) return;

    _readingSubscription = repository.watchLatest().listen(
      (value) {
        reading = value;
        isReadingLoading = false;
        readingError = null;
        notifyListeners();
      },
      onError: (Object cause) {
        isReadingLoading = false;
        readingError = switch (cause) {
          DataFailure(:final detail?) =>
            'Não foi possível carregar as leituras: $detail',
          _ => 'Não foi possível carregar as leituras.',
        };
        notifyListeners();
      },
    );

    // Reavalia "há X s" a cada segundo, mesmo sem leitura nova
    _readingTicker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (reading != null) notifyListeners();
    });
  }

  @override
  void dispose() {
    _readingSubscription?.cancel();
    _readingTicker?.cancel();
    super.dispose();
  }
}
