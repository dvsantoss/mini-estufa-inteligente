import 'package:estufa/core/config/app_theme.dart';
import 'package:estufa/data/repositories/command_repository.dart';
import 'package:estufa/data/repositories/reading_repository.dart';
import 'package:estufa/data/services/speech_service.dart';
import 'package:estufa/domain/models/command_entry.dart';
import 'package:estufa/domain/models/greenhouse_command.dart';
import 'package:estufa/domain/models/reading.dart';
import 'package:estufa/ui/greenhouse/dashboard_view_model.dart';
import 'package:estufa/ui/voice/voice_command_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart' show GoogleFonts;
import 'package:provider/provider.dart';

class _FakeSpeechService implements SpeechService {
  void Function(String words, bool isFinal)? onResult;
  void Function()? onStopped;

  @override
  Future<bool> initialize() async => true;

  @override
  Future<void> listen({
    required void Function(String words, bool isFinal) onResult,
    required void Function(String errorCode) onError,
    required void Function() onStopped,
  }) async {
    this.onResult = onResult;
    this.onStopped = onStopped;
  }

  @override
  Future<void> stop() async {}

  @override
  Future<void> cancel() async {}
}

class _FakeCommandRepository implements CommandRepository {
  final sent = <String>[];

  @override
  Future<void> send(GreenhouseCommand command) async => sent.add(command.text);

  @override
  Future<void> sendWindow(int angle) async => sent.add('JANELA $angle');

  @override
  Stream<List<CommandEntry>> watchRecent({int limit = 4}) =>
      const Stream.empty();
}

class _FakeReadingRepository implements ReadingRepository {
  @override
  Stream<Reading?> watchLatest() =>
      Stream.value(Reading.fromMap({'modo': 'AUTO'}));

  @override
  Future<List<Reading>> fetchSince(DateTime since) async => const [];
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  Future<(_FakeSpeechService, _FakeCommandRepository)> openVoice(
    WidgetTester tester,
  ) async {
    // Celular pequeno (360 x 780 dp) para pegar overflow
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final speech = _FakeSpeechService();
    final commands = _FakeCommandRepository();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<SpeechService>.value(value: speech),
          Provider<CommandRepository>.value(value: commands),
          ChangeNotifierProvider(
            create: (_) =>
                DashboardViewModel(_FakeReadingRepository())..start(),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  Navigator.of(context).push(VoiceCommandView.route()),
              child: const Text('abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    return (speech, commands);
  }

  testWidgets('tela de voz mostra a frase e o cartão VAI ENVIAR', (
    tester,
  ) async {
    final (speech, commands) = await openVoice(tester);

    expect(find.text('● OUVINDO'), findsOneWidget);
    expect(find.text('fale um comando…'), findsOneWidget);

    speech.onResult!('liga a bomba', true);
    await tester.pumpAndSettle();

    expect(find.text('"liga a bomba"'), findsOneWidget);
    expect(find.text('ENVIADO'), findsOneWidget);
    expect(find.text('› MANUAL'), findsOneWidget);
    expect(find.text('› BOMBA ON'), findsOneWidget);
    expect(
      find.text('Está em AUTO: o app troca para MANUAL antes.'),
      findsOneWidget,
    );
    expect(commands.sent, ['MANUAL', 'BOMBA ON']);

    await tester.tap(find.text('FECHAR'));
    await tester.pumpAndSettle();
    expect(find.text('abrir'), findsOneWidget);

    // Desmonta para cancelar o timer de 1 s do dashboard
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('enquanto anota mostra o carregamento, sem "não ouvi"', (
    tester,
  ) async {
    final (speech, _) = await openVoice(tester);

    speech.onStopped!();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('✎ ANOTANDO'), findsOneWidget);
    expect(find.byIcon(Icons.edit), findsOneWidget);
    expect(find.textContaining('Não ouvi'), findsNothing);

    // Depois da espera sem frase, aí sim avisa
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    expect(find.text('TOQUE PARA FALAR'), findsOneWidget);
    expect(find.textContaining('Não ouvi'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('rodapé troca a dica e abre a lista de frases', (tester) async {
    await openVoice(tester);

    expect(find.text('tente: "liga a bomba"'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('tente: "ativar ventilação"'), findsOneWidget);

    await tester.tap(find.text('VER TODAS AS FRASES ›'));
    await tester.pumpAndSettle();
    expect(find.text('Frases aceitas'), findsOneWidget);
    expect(find.text('"modo econômico"'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });
}
