import '../services/speech_service.dart';

/// Reconhecimento de voz para os view models; o plugin fica no service.
class SpeechRepository {
  SpeechRepository(this._service);

  final SpeechService _service;

  /// Pede a permissão do microfone na primeira vez; false se negada.
  Future<bool> initialize() => _service.initialize();

  Future<void> listen({
    required void Function(String words, bool isFinal) onResult,
    required void Function(String errorCode) onError,
    required void Function() onStopped,
  }) => _service.listen(
    onResult: onResult,
    onError: onError,
    onStopped: onStopped,
  );

  Future<void> stop() => _service.stop();

  Future<void> cancel() => _service.cancel();
}
