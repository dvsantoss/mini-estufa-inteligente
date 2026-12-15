import 'dart:async';

import 'package:estufa/app.dart';
import 'package:estufa/core/config/app_theme.dart';
import 'package:estufa/data/repositories/auth_repository.dart';
import 'package:estufa/data/repositories/command_repository.dart';
import 'package:estufa/data/repositories/config_repository.dart';
import 'package:estufa/data/repositories/reading_repository.dart';
import 'package:estufa/domain/models/auth_change.dart';
import 'package:estufa/domain/models/command_entry.dart';
import 'package:estufa/domain/models/config.dart';
import 'package:estufa/domain/models/greenhouse_command.dart';
import 'package:estufa/domain/models/reading.dart';
import 'package:estufa/ui/auth/login_view.dart';
import 'package:estufa/ui/auth/new_password_view.dart';
import 'package:estufa/ui/auth/session_view_model.dart';
import 'package:estufa/ui/controls/controls_view.dart';
import 'package:estufa/ui/controls/controls_view_model.dart';
import 'package:estufa/ui/greenhouse/dashboard_view_model.dart';
import 'package:estufa/ui/history/history_view.dart';
import 'package:estufa/ui/history/history_view_model.dart';
import 'package:estufa/ui/settings/config_view_model.dart';
import 'package:estufa/ui/settings/settings_view.dart';
import 'package:estufa/ui/shell/app_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart' show GoogleFonts;
import 'package:provider/provider.dart';

import 'fake_auth_repository.dart';

class _FakeReadingRepository implements ReadingRepository {
  _FakeReadingRepository(this.reading);

  final Reading reading;

  @override
  Reading? get latest => reading;

  @override
  Stream<Reading?> watchLatest() => Stream.value(reading);

  // Leitura atual e uma de 5 min antes com a bomba ainda desligada
  @override
  Future<List<Reading>> fetchSince(DateTime since) async => [
    Reading.fromMap({
      'created_at': reading.createdAt!
          .subtract(const Duration(minutes: 5))
          .toIso8601String(),
      'temperatura': 24.1,
      'umidadeSolo': 34,
      'bomba': false,
    }),
    reading,
  ];
}

class _FakeCommandRepository implements CommandRepository {
  final sent = <String>[];

  @override
  Future<void> send(GreenhouseCommand command) async => sent.add(command.text);

  @override
  Future<void> sendWindow(int angle) async => sent.add('JANELA $angle');

  @override
  Stream<List<CommandEntry>> watchRecent({int limit = 4}) => Stream.value([
    const CommandEntry(command: 'BOMBA ON', isExecuted: false),
    const CommandEntry(command: 'MANUAL', isExecuted: true),
  ]);
}

class _FakeConfigRepository implements ConfigRepository {
  static const _config = Config(
    soilMoistureMin: 45,
    temperatureMax: 28,
    profile: 'Hortaliças',
  );

  @override
  Stream<Config> watchSaved() => Stream.value(_config);

  @override
  Future<Config?> fetch() async => _config;

  @override
  Future<void> save(Config config) async {}
}

Reading _reading({required Duration age, String mode = 'MANUAL'}) =>
    Reading.fromMap({
      'created_at': DateTime.now().subtract(age).toUtc().toIso8601String(),
      'temperatura': 25.3,
      'umidadeAr': 61,
      'umidadeSolo': 42,
      'luminosidade': 70,
      'bomba': true,
      'cooler': false,
      'janela': 'fechada',
      'anguloJanela': 0,
      'modo': mode,
      'seguranca': true,
      'ventilacaoMaxima': false,
      'modoEconomico': false,
      'irrigacaoRapida': false,
      'alerta': 'falha_dht',
    });

// Celular pequeno (360 x 780 dp) para pegar overflow
void _smallPhone(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

Future<_FakeCommandRepository> _pumpApp(
  WidgetTester tester,
  Reading reading, {
  FakeAuthRepository? auth,
}) async {
  _smallPhone(tester);

  final commands = _FakeCommandRepository();
  final readings = _FakeReadingRepository(reading);
  final config = _FakeConfigRepository();
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => DashboardViewModel(readings, config)..start(),
        ),
        ChangeNotifierProvider(
          create: (_) => HistoryViewModel(readings, config)..start(),
        ),
        ChangeNotifierProvider(
          create: (_) => ControlsViewModel(commands, readings)..start(),
        ),
        ChangeNotifierProvider(
          create: (_) => ConfigViewModel(config, commands, readings)..start(),
        ),
        ChangeNotifierProvider(
          create: (_) => SessionViewModel(
            auth ?? FakeAuthRepository(currentUser: testUser),
          )..start(),
        ),
      ],
      child: MaterialApp(theme: AppTheme.light, home: const AppShell()),
    ),
  );
  await tester.pump();
  return commands;
}

// Rola a lista da aba até o item, pois o ListView só monta o que está perto da tela
Future<void> _scrollTo(WidgetTester tester, Type view, Finder item) =>
    tester.scrollUntilVisible(
      item,
      200,
      scrollable: find.descendant(
        of: find.byType(view),
        matching: find.byType(Scrollable),
      ),
    );

Future<void> _unmount(WidgetTester tester) async {
  // Desmonta para cancelar os timers de 1 s da leitura atual
  await tester.pumpWidget(const SizedBox());
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('aba Estufa monta as quatro abas de sensor', (tester) async {
    await _pumpApp(tester, _reading(age: const Duration(seconds: 3)));

    expect(find.text('25,3°'), findsOneWidget);
    expect(find.text('ZONA 26–28 °C · HISTERESE'), findsOneWidget);

    await tester.tap(find.text('SOLO'));
    await tester.pump();
    expect(find.text('IRRIGA 45% → PARA 70%'), findsOneWidget);

    await tester.tap(find.text('LUZ'));
    await tester.pump();
    expect(find.text('LUMINOSIDADE · LDR'), findsOneWidget);

    await _unmount(tester);
  });

  testWidgets('sem sinal mostra o aviso da tela 2f', (tester) async {
    await _pumpApp(tester, _reading(age: const Duration(minutes: 3)));

    expect(find.text('Última leitura há 3 min'), findsOneWidget);
    expect(find.text('SINAL'), findsOneWidget);

    await _unmount(tester);
  });

  testWidgets('Controles e Ajustes montam e enviam comandos', (tester) async {
    final commands = await _pumpApp(
      tester,
      _reading(age: const Duration(seconds: 3)),
    );

    await tester.tap(find.text('Controles'));
    await tester.pumpAndSettle();
    await _scrollTo(tester, ControlsView, find.text('› BOMBA ON'));
    expect(find.text('› BOMBA ON'), findsOneWidget);

    await tester.tap(find.text('STATUS'));
    await tester.pump();
    expect(commands.sent, ['STATUS']);

    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();
    await _scrollTo(tester, SettingsView, find.text('SALVAR'));
    expect(find.text('em uso na estufa: hortaliças.'), findsOneWidget);

    await tester.ensureVisible(find.text('SALVAR'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('SALVAR'));
    await tester.pumpAndSettle();
    expect(commands.sent.last, 'AUTO');

    await _unmount(tester);
  });

  testWidgets('Ajustes mostra a conta e sai', (tester) async {
    final auth = FakeAuthRepository(currentUser: testUser);
    await _pumpApp(
      tester,
      _reading(age: const Duration(seconds: 3)),
      auth: auth,
    );

    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();
    await _scrollTo(tester, SettingsView, find.text('SAIR'));
    expect(find.text('davi@email.com'), findsOneWidget);

    await tester.tap(find.text('SAIR'));
    await tester.pump();
    expect(auth.calls, ['signOut']);

    await _unmount(tester);
  });

  testWidgets('App troca login e abas conforme a sessão', (tester) async {
    _smallPhone(tester);
    final auth = FakeAuthRepository();
    final readings = _FakeReadingRepository(
      _reading(age: const Duration(seconds: 3)),
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<AuthRepository>.value(value: auth),
          Provider<ReadingRepository>.value(value: readings),
          Provider<CommandRepository>.value(value: _FakeCommandRepository()),
          Provider<ConfigRepository>.value(value: _FakeConfigRepository()),
          ChangeNotifierProvider(
            create: (_) => SessionViewModel(auth)..start(),
          ),
        ],
        child: const App(),
      ),
    );
    expect(find.byType(LoginView), findsOneWidget);
    expect(find.text('CONTINUAR COM GOOGLE'), findsOneWidget);

    // Formulário de e-mail no bottom sheet
    await tester.tap(find.text('ENTRAR COM E-MAIL'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'davi@email.com');
    await tester.enterText(find.byType(TextField).at(1), '123456');
    await tester.pump();
    await tester.tap(find.text('ENTRAR'));
    await tester.pump();
    expect(auth.calls, ['signIn davi@email.com']);

    // A sessão nasce pelo stream e o app aparece no lugar do login
    auth.emit(testUser);
    await tester.pumpAndSettle();
    expect(find.byType(LoginView), findsNothing);
    expect(find.byType(AppShell), findsOneWidget);

    auth.emit(null);
    await tester.pumpAndSettle();
    expect(find.byType(LoginView), findsOneWidget);

    await _unmount(tester);
  });

  testWidgets('Esqueci a senha envia o link e o link pede senha nova', (
    tester,
  ) async {
    _smallPhone(tester);
    final auth = FakeAuthRepository();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<AuthRepository>.value(value: auth),
          Provider<ReadingRepository>.value(
            value: _FakeReadingRepository(
              _reading(age: const Duration(seconds: 3)),
            ),
          ),
          Provider<CommandRepository>.value(value: _FakeCommandRepository()),
          Provider<ConfigRepository>.value(value: _FakeConfigRepository()),
          ChangeNotifierProvider(
            create: (_) => SessionViewModel(auth)..start(),
          ),
        ],
        child: const App(),
      ),
    );

    await tester.tap(find.text('ENTRAR COM E-MAIL'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('esqueci a senha'));
    await tester.pumpAndSettle();
    expect(find.text('Esqueci a senha'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'davi@email.com');
    await tester.pump();
    await tester.tap(find.text('ENVIAR LINK'));
    await tester.pumpAndSettle();
    expect(auth.calls, ['resetPassword davi@email.com']);
    expect(find.textContaining('enviamos um link'), findsOneWidget);

    // O link do e-mail abre o app logado, mas na tela de senha nova
    auth.emit(testUser, kind: AuthChangeKind.passwordRecovery);
    await tester.pumpAndSettle();
    expect(find.byType(NewPasswordView), findsOneWidget);
    expect(find.byType(AppShell), findsNothing);

    await tester.enterText(find.byType(TextField), 'nova123');
    await tester.pump();
    await tester.tap(find.text('SALVAR SENHA'));
    await tester.pumpAndSettle();
    expect(auth.calls.last, 'updatePassword');
    expect(find.byType(NewPasswordView), findsNothing);
    expect(find.byType(AppShell), findsOneWidget);

    await _unmount(tester);
  });

  testWidgets('Histórico carrega ao abrir a aba e troca a métrica', (
    tester,
  ) async {
    await _pumpApp(tester, _reading(age: const Duration(seconds: 3)));

    await tester.tap(find.text('Histórico'));
    await tester.pumpAndSettle();
    expect(find.text('MÉDIA'), findsOneWidget);
    expect(find.text('24,7 °C'), findsOneWidget);

    await tester.tap(find.text('SOLO'));
    await tester.pump();
    expect(find.text('34% – 42%'), findsOneWidget);

    await _scrollTo(tester, HistoryView, find.text('Bomba ligou · solo 42%'));
    expect(find.text('Bomba ligou · solo 42%'), findsOneWidget);

    await _unmount(tester);
  });
}
