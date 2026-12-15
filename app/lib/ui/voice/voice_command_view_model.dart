import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/repositories/command_repository.dart';
import '../../data/repositories/reading_repository.dart';
import '../../data/repositories/speech_repository.dart';
import '../../domain/models/voice_action.dart';
import '../../domain/parsers/voice_command_parser.dart';

class VoiceCommandViewModel extends ChangeNotifier {
  VoiceCommandViewModel(
    this._speechRepository,
    this._commandRepository,
    this._readingRepository, {
    this._parser = const VoiceCommandParser(),
    // Quanto esperar o resultado final depois que o microfone fecha
    this._resultGrace = const Duration(milliseconds: 2500),
  });

  final SpeechRepository _speechRepository;
  final CommandRepository _commandRepository;
  final ReadingRepository _readingRepository;
  final VoiceCommandParser _parser;
  final Duration _resultGrace;

  bool isListening = false;

  /// Microfone fechado, esperando o reconhecedor entregar a frase final.
  bool isProcessing = false;
  bool isSending = false;
  bool isSent = false;
  String recognizedText = '';
  VoicePlan? plan;
  String? error;
  bool _disposed = false;
  String? _pendingErrorCode;
  Timer? _graceTimer;

  /// Frase ouvida até o fim, mas sem comando correspondente.
  bool get isUnrecognized =>
      !isListening &&
      !isProcessing &&
      recognizedText.isNotEmpty &&
      plan == null &&
      error == null;

  Future<void> listen() async {
    if (isListening || isProcessing || isSending) return;
    isSent = false;
    recognizedText = '';
    plan = null;
    error = null;
    _pendingErrorCode = null;
    isListening = true;
    _notify();

    final available = await _speechRepository.initialize();
    if (_disposed) return;
    if (!available) {
      isListening = false;
      error =
          'Reconhecimento de voz indisponível. Permita o uso do microfone '
          'nas configurações do aparelho.';
      _notify();
      return;
    }

    await _speechRepository.listen(
      onResult: _onResult,
      onError: _onError,
      onStopped: _onStopped,
    );
  }

  Future<void> stop() async {
    _onStopped();
    await _speechRepository.stop();
  }

  void _onResult(String words, bool isFinal) {
    if (!isListening && !isProcessing) return;
    recognizedText = words;
    if (isFinal) _finish();
    _notify();
  }

  // Erro não encerra na hora: o Android manda error_no_match e às vezes a
  // frase final logo depois
  void _onError(String errorCode) {
    _pendingErrorCode = errorCode;
    _onStopped();
  }

  void _onStopped() {
    if (!isListening) return;
    isListening = false;
    isProcessing = true;
    _graceTimer = Timer(_resultGrace, _finish);
    _notify();
  }

  // Fecha a escuta: com frase, interpreta (a parcial vale como final);
  // sem frase, explica o que houve
  void _finish() {
    if (!isListening && !isProcessing) return;
    _graceTimer?.cancel();
    isListening = false;
    isProcessing = false;

    if (recognizedText.trim().isNotEmpty) {
      _handlePhrase(recognizedText);
    } else {
      error = switch (_pendingErrorCode) {
        null || 'error_no_match' || 'error_speech_timeout' =>
          'Não ouvi nada. Toque no microfone e fale de novo.',
        _ => 'Falha no reconhecimento de voz. Tente de novo.',
      };
    }
    _notify();
  }

  Future<void> _handlePhrase(String phrase) async {
    final action = _parser.parse(phrase);
    if (action == null) return;

    final reading = _readingRepository.latest;
    final newPlan = VoicePlan.build(
      action,
      mode: reading?.mode,
      isEco: reading?.ecoMode ?? false,
    );
    plan = newPlan;
    await _send(newPlan);
  }

  Future<void> _send(VoicePlan plan) async {
    isSending = true;
    _notify();

    try {
      // Em sequência: o ESP32 executa a fila por id, então MANUAL vem antes
      for (final action in plan.actions) {
        await switch (action) {
          CommandAction(:final command) => _commandRepository.send(command),
          WindowAction(:final angle) => _commandRepository.sendWindow(angle),
        };
      }
      isSent = true;
    } catch (_) {
      error = 'Não foi possível enviar o comando. Verifique a conexão.';
    } finally {
      isSending = false;
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _graceTimer?.cancel();
    _speechRepository.cancel();
    super.dispose();
  }
}
