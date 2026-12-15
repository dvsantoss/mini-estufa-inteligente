import '../models/greenhouse_command.dart';
import '../models/voice_action.dart';

enum _Target {
  status,
  irrigation,
  ventilation,
  pump,
  window,
  eco,
  safety,
  auto,
  manual,
}

/// Converte a frase reconhecida em uma ação da estufa.
///
/// Procura palavras-chave (alvo + verbo) depois de tirar acentos, maiúsculas
/// e pontuação. Frases ambíguas (dois alvos, ou "liga" e "desliga" juntos)
/// devolvem null em vez de arriscar o comando errado.
class VoiceCommandParser {
  const VoiceCommandParser();

  static const _onVerbs = {
    'liga', 'ligar', 'ligue', //
    'ativa', 'ativar', 'ative', //
    'abre', 'abrir', 'abra', //
    'aciona', 'acionar', 'acione', //
  };

  static const _offVerbs = {
    'desliga', 'desligar', 'desligue', //
    'desativa', 'desativar', 'desative', //
    'fecha', 'fechar', 'feche', //
    'parar', 'pare', //
  };

  static const _targetWords = {
    _Target.status: {'status', 'estado'},
    _Target.irrigation: {'irrigar', 'irriga', 'irrigue', 'irrigacao'},
    _Target.ventilation: {'ventilacao', 'ventilador', 'ventoinha', 'cooler'},
    _Target.pump: {'bomba'},
    _Target.window: {'janela'},
    _Target.eco: {'eco', 'economico', 'economia'},
    _Target.safety: {'seguranca'},
    _Target.auto: {'automatico', 'automatica', 'auto'},
    _Target.manual: {'manual'},
  };

  static const _maxWords = {'maxima', 'maximo', 'total'};

  VoiceAction? parse(String phrase) {
    final tokens = normalize(phrase).split(' ');
    final words = tokens.toSet();
    final isOn = words.any(_onVerbs.contains);
    // "para" também é preposição ("liga a bomba para mim"); só vale no início
    final isOff = words.any(_offVerbs.contains) || tokens.first == 'para';
    if (isOn && isOff) return null;

    final targets = {
      for (final MapEntry(key: target, value: keys) in _targetWords.entries)
        if (words.any(keys.contains)) target,
    };
    // "bomba de irrigação" é a bomba; "status da bomba" é o status
    if (targets.contains(_Target.pump)) targets.remove(_Target.irrigation);
    if (targets.contains(_Target.status) && !isOn && !isOff) {
      return const CommandAction(GreenhouseCommand.status);
    }
    if (targets.length != 1) return null;

    final polarity = isOn ? true : (isOff ? false : null);

    return switch (targets.single) {
      _Target.status => null,
      _Target.irrigation =>
        isOff ? null : const CommandAction(GreenhouseCommand.irrigate),
      _Target.ventilation when words.any(_maxWords.contains) => CommandAction(
        isOff ? GreenhouseCommand.ventMaxOff : GreenhouseCommand.ventMaxOn,
      ),
      _Target.ventilation => _toggle(
        polarity,
        GreenhouseCommand.ventilationOn,
        GreenhouseCommand.ventilationOff,
      ),
      _Target.pump => _toggle(
        polarity,
        GreenhouseCommand.pumpOn,
        GreenhouseCommand.pumpOff,
      ),
      _Target.window => switch (polarity) {
        true => const WindowAction(windowOpenAngle),
        false => const WindowAction(windowClosedAngle),
        null => null,
      },
      _Target.eco => CommandAction(
        isOff ? GreenhouseCommand.ecoOff : GreenhouseCommand.ecoOn,
      ),
      _Target.safety => _toggle(
        polarity,
        GreenhouseCommand.safetyOn,
        GreenhouseCommand.safetyOff,
      ),
      // "desativar modo automático" = manual, e vice-versa
      _Target.auto => CommandAction(
        isOff ? GreenhouseCommand.manual : GreenhouseCommand.auto,
      ),
      _Target.manual => CommandAction(
        isOff ? GreenhouseCommand.auto : GreenhouseCommand.manual,
      ),
    };
  }

  static VoiceAction? _toggle(
    bool? polarity,
    GreenhouseCommand on,
    GreenhouseCommand off,
  ) => switch (polarity) {
    true => CommandAction(on),
    false => CommandAction(off),
    null => null,
  };

  static const _accents = {
    'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a', //
    'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e', //
    'í': 'i', 'ì': 'i', 'î': 'i', 'ï': 'i', //
    'ó': 'o', 'ò': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o', //
    'ú': 'u', 'ù': 'u', 'û': 'u', 'ü': 'u', //
    'ç': 'c', //
  };

  /// Minúsculas, sem acentos e sem pontuação, com um espaço entre palavras.
  static String normalize(String phrase) {
    final lower = phrase.toLowerCase();
    final plain = StringBuffer();
    for (final char in lower.split('')) {
      plain.write(_accents[char] ?? char);
    }
    return plain.toString().replaceAll(RegExp('[^a-z0-9]+'), ' ').trim();
  }
}
