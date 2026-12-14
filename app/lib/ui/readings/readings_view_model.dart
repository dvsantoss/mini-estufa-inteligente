import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/repositories/reading_repository.dart';
import '../../domain/models/reading.dart';

class ReadingsViewModel extends ChangeNotifier {
  ReadingsViewModel(this._repository);

  final ReadingRepository _repository;
  StreamSubscription<Reading?>? _subscription;

  Reading? reading;
  bool isLoading = true;
  String? error;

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
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
