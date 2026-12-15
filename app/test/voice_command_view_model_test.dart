import 'package:estufa/data/repositories/command_repository.dart';
import 'package:estufa/data/repositories/reading_repository.dart';
import 'package:estufa/data/repositories/speech_repository.dart';
import 'package:estufa/domain/models/command_entry.dart';
import 'package:estufa/domain/models/greenhouse_command.dart';
import 'package:estufa/domain/models/reading.dart';
import 'package:estufa/ui/voice/voice_command_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeSpeechRepository implements SpeechRepository {
  _FakeSpeechRepository({this.available = true});

  final bool available;
  void Function(String words, bool isFinal)? onResult;
  void Function(String errorCode)? onError;
  void Function()? onStopped;

  @override
  Future<bool> initialize() async => available;

  @override
  Future<void> listen({
    required void Function(String words, bool isFinal) onResult,
    required void Function(String errorCode) onError,
    required void Function() onStopped,
  }) async {
    this.onResult = onResult;
    this.onError = onError;
    this.onStopped = onStopped;
  }

  @override
  Future<void> stop() async {}

  @override
  Future<void> cancel() async {}
}

class _FakeCommandRepository implements CommandRepository {
  _FakeCommandRepository({this.fails = false});

  final bool fails;
  final sent = <String>[];

  @override
  Future<void> send(GreenhouseCommand command) async {
    if (fails) throw Exception('offline');
    sent.add(command.text);
  }

  @override
  Future<void> sendWindow(int angle) async => sent.add('JANELA $angle');

  @override
  Stream<List<CommandEntry>> watchRecent({int limit = 4}) =>
      const Stream.empty();
}

class _FakeReadingRepository implements ReadingRepository {
  _FakeReadingRepository(this.latest);

  @override
  final Reading? latest;

  @override
  Stream<Reading?> watchLatest() => Stream.value(latest);

  @override
  Future<List<Reading>> fetchSince(DateTime since) async => const [];
}

Reading _reading(String mode) => Reading.fromMap({'modo': mode});

void main() {
  late _FakeSpeechRepository speech;
  late _FakeCommandRepository commands;

  const grace = Duration(milliseconds: 50);

  VoiceCommandViewModel build({Reading? reading}) => VoiceCommandViewModel(
    speech,
    commands,
    _FakeReadingRepository(reading),
    resultGrace: grace,
  );

  Future<void> waitGrace() => Future.delayed(grace * 2);

  setUp(() {
    speech = _FakeSpeechRepository();
    commands = _FakeCommandRepository();
  });

  test('em AUTO envia MANUAL antes do comando', () async {
    final voice = build(reading: _reading('AUTO'));
    await voice.listen();
    expect(voice.isListening, isTrue);

    speech.onResult!('liga a', false);
    expect(voice.recognizedText, 'liga a');
    expect(commands.sent, isEmpty);

    speech.onResult!('liga a bomba', true);
    await pumpEventQueue();

    expect(commands.sent, ['MANUAL', 'BOMBA ON']);
    expect(voice.plan!.switchesToManual, isTrue);
    expect(voice.isSent, isTrue);
    expect(voice.isListening, isFalse);
  });

  test('em MANUAL envia só o comando', () async {
    final voice = build(reading: _reading('MANUAL'));
    await voice.listen();

    speech.onResult!('abrir janela', true);
    await pumpEventQueue();

    expect(commands.sent, ['JANELA 90']);
  });

  test('frase sem comando não envia nada', () async {
    final voice = build();
    await voice.listen();

    speech.onResult!('bom dia', true);
    await pumpEventQueue();

    expect(commands.sent, isEmpty);
    expect(voice.isUnrecognized, isTrue);
  });

  test('microfone negado mostra erro', () async {
    speech = _FakeSpeechRepository(available: false);
    final voice = build();
    await voice.listen();

    expect(voice.isListening, isFalse);
    expect(voice.error, contains('microfone'));
  });

  test('silêncio espera um pouco e só então avisa', () async {
    final voice = build();
    await voice.listen();

    speech.onStopped!();
    expect(voice.isProcessing, isTrue);
    expect(voice.error, isNull);

    await waitGrace();
    expect(voice.isProcessing, isFalse);
    expect(voice.error, contains('Não ouvi'));
    expect(voice.isUnrecognized, isFalse);
  });

  test('error_no_match antes da frase final não vira "não entendi"', () async {
    final voice = build(reading: _reading('MANUAL'));
    await voice.listen();

    speech.onError!('error_no_match');
    expect(voice.isProcessing, isTrue);
    expect(voice.error, isNull);
    expect(voice.isUnrecognized, isFalse);

    speech.onResult!('modo automático', true);
    await pumpEventQueue();
    expect(voice.isProcessing, isFalse);
    expect(voice.error, isNull);
    expect(commands.sent, ['AUTO']);

    // O timer de espera foi cancelado: nada muda depois
    await waitGrace();
    expect(voice.error, isNull);
  });

  test('microfone fecha antes da frase final chegar', () async {
    final voice = build(reading: _reading('MANUAL'));
    await voice.listen();

    speech.onResult!('desliga', false);
    speech.onStopped!();
    expect(voice.isProcessing, isTrue);

    speech.onResult!('desliga o cooler', true);
    await pumpEventQueue();
    expect(commands.sent, ['VENT OFF']);
  });

  test('sem frase final, usa a parcial depois da espera', () async {
    final voice = build(reading: _reading('MANUAL'));
    await voice.listen();

    speech.onResult!('status', false);
    speech.onStopped!();
    await waitGrace();

    expect(commands.sent, ['STATUS']);
  });

  test('falha ao enviar vira mensagem de erro', () async {
    commands = _FakeCommandRepository(fails: true);
    final voice = build(reading: _reading('MANUAL'));
    await voice.listen();

    speech.onResult!('status', true);
    await pumpEventQueue();

    expect(voice.isSent, isFalse);
    expect(voice.error, contains('conexão'));
  });
}
