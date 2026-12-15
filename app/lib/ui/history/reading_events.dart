import '../../domain/models/reading.dart';
import '../core/format.dart';

typedef ReadingEvent = ({DateTime time, String description});

/// Anotações derivadas das mudanças de estado entre leituras seguidas.
///
/// Recebe as leituras da mais antiga para a mais nova e devolve a mais nova
/// primeiro. Estados nulos (coluna sem valor) não geram anotação.
List<ReadingEvent> deriveEvents(List<Reading> readings) {
  final events = <ReadingEvent>[];

  for (var i = 1; i < readings.length; i++) {
    final previous = readings[i - 1];
    final current = readings[i];
    final time = current.createdAt;
    if (time == null) continue;

    for (final description in _changes(previous, current)) {
      events.add((time: time, description: description));
    }
  }

  return events.reversed.toList();
}

Iterable<String> _changes(Reading previous, Reading current) sync* {
  final soil = current.soilMoisture == null
      ? ''
      : ' · solo ${current.soilMoisture}%';
  final temperature = current.temperature == null
      ? ''
      : ' · ${formatDecimal(current.temperature!)} °C';

  final pump = _turned(previous.isPumpOn, current.isPumpOn);
  if (pump != null) yield '${pump ? 'Bomba ligou' : 'Bomba desligou'}$soil';

  final cooler = _turned(previous.isCoolerOn, current.isCoolerOn);
  final window = _turned(previous.isWindowOpen, current.isWindowOpen);

  // Cooler e janela mudando juntos é a ventilação (VENT ON/OFF)
  if (cooler != null && cooler == window) {
    yield '${cooler ? 'Ventilação ligou' : 'Ventilação desligou'}$temperature';
  } else {
    if (cooler != null) {
      yield '${cooler ? 'Cooler ligou' : 'Cooler desligou'}$temperature';
    }
    if (window != null) {
      yield '${window ? 'Janela abriu' : 'Janela fechou'}$temperature';
    }
  }

  final mode = current.mode;
  if (previous.mode != null && mode != null && previous.mode != mode) {
    yield 'Modo ${mode.text}';
  }
}

// Novo estado quando mudou; null quando igual ou desconhecido
bool? _turned(bool? before, bool? after) =>
    before == null || after == null || before == after ? null : after;

// Ex.: "08:05"
String formatEventTime(DateTime time) {
  final local = time.toLocal();
  String twoDigits(int value) => value.toString().padLeft(2, '0');
  return '${twoDigits(local.hour)}:${twoDigits(local.minute)}';
}
