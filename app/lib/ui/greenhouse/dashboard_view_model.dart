import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/repositories/config_repository.dart';
import '../../data/repositories/reading_repository.dart';
import '../../domain/models/config.dart';
import '../core/latest_reading_state.dart';

class DashboardViewModel extends ChangeNotifier with LatestReadingState {
  DashboardViewModel(this._readingRepository, this._configRepository);

  final ReadingRepository _readingRepository;
  final ConfigRepository _configRepository;
  StreamSubscription<Config>? _configSubscription;

  // Limites gravados no banco, para as zonas dos sensores
  Config config = Config.fromMap(const {});

  void start() {
    watchReadings(_readingRepository);
    _configSubscription ??= _configRepository.watchSaved().listen((value) {
      config = value;
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _configSubscription?.cancel();
    super.dispose();
  }
}
