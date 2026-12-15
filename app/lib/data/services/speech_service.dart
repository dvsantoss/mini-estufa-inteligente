import 'package:speech_to_text/speech_to_text.dart';

// Única camada que conversa com o reconhecimento de voz do aparelho
class SpeechService {
  SpeechService([SpeechToText? speech]) : _speech = speech ?? SpeechToText();

  static const localeId = 'pt_BR';

  final SpeechToText _speech;

  // O plugin só registra os callbacks no primeiro initialize, por isso o
  // service guarda os da escuta atual e repassa
  void Function(String errorCode)? _onError;
  void Function()? _onStopped;

  /// Pede a permissão do microfone na primeira vez; false se negada.
  Future<bool> initialize() => _speech.initialize(
    onError: (error) => _onError?.call(error.errorMsg),
    onStatus: (status) {
      // Microfone fechou; o resultado final ainda pode chegar depois
      if (status == SpeechToText.notListeningStatus ||
          status == SpeechToText.doneStatus) {
        _onStopped?.call();
      }
    },
  );

  Future<void> listen({
    required void Function(String words, bool isFinal) onResult,
    required void Function(String errorCode) onError,
    required void Function() onStopped,
  }) async {
    _onError = onError;
    _onStopped = onStopped;
    await _speech.listen(
      onResult: (result) =>
          onResult(result.recognizedWords, result.finalResult),
      listenOptions: SpeechListenOptions(
        localeId: localeId,
        listenFor: const Duration(seconds: 10),
        pauseFor: const Duration(seconds: 3),
        // No Android o error_no_match às vezes chega antes do resultado final
        cancelOnError: false,
      ),
    );
  }

  Future<void> stop() => _speech.stop();

  Future<void> cancel() {
    _onError = null;
    _onStopped = null;
    return _speech.cancel();
  }
}
