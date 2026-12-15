import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/repositories/command_repository.dart';
import '../../data/repositories/reading_repository.dart';
import '../../domain/models/command_entry.dart';
import '../../domain/models/greenhouse_command.dart';
import '../core/latest_reading_state.dart';

class ControlsViewModel extends ChangeNotifier with LatestReadingState {
  ControlsViewModel(this._commandRepository, this._readingRepository);

  final CommandRepository _commandRepository;
  final ReadingRepository _readingRepository;
  StreamSubscription<List<CommandEntry>>? _subscription;

  List<CommandEntry> commands = [];
  bool isSending = false;
  String? lastError;

  void start() {
    watchReadings(_readingRepository);
    if (_subscription != null) return;
    _subscription = _commandRepository
        .watchRecent(limit: 4)
        .listen(
          (rows) {
            commands = rows;
            notifyListeners();
          },
          onError: (Object _) {
            // Falha ao carregar a fila não bloqueia o envio de comandos.
            notifyListeners();
          },
        );
  }

  Future<void> send(GreenhouseCommand command) =>
      _run(() => _commandRepository.send(command));

  Future<void> sendWindow(int angle) =>
      _run(() => _commandRepository.sendWindow(angle));

  Future<void> _run(Future<void> Function() action) async {
    // Toque duplo enquanto envia não gera comando repetido na fila
    if (isSending) return;
    isSending = true;
    lastError = null;
    notifyListeners();

    try {
      await action();
    } catch (_) {
      lastError = 'Não foi possível enviar o comando. Verifique a conexão.';
    } finally {
      isSending = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
