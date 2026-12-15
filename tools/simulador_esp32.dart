// Simulador da placa: faz o papel do ESP32 no Supabase enquanto ela não está montada.
//
// Uso, na raiz do repositório:
//   dart run tools/simulador_esp32.dart [--env app/env.json] [--cenario normal|quente|seco] [--sem-envio]
//
// Repete a lógica do firmware (firmware/mini-estufa-esp32/mini-estufa-esp32.ino):
// mesmo JSON em "leituras", mesmos comandos de "comandos", mesma leitura da "config".
// Digite comandos no terminal como no Monitor Serial; "SIM AJUDA" lista os de simulação.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

// Mesmos valores do firmware
const sendInterval = Duration(seconds: 10);
const ecoSendInterval = Duration(seconds: 30);
const configInterval = Duration(seconds: 15);
const commandInterval = Duration(seconds: 2);

const defaultSoilMin = 35;
const defaultTempMax = 28.0;
const defaultProfile = 'Personalizado';
const soilHysteresis = 25;
const tempHysteresis = 2.0;
const soilMinAccepted = 10;
const soilMaxAccepted = 70;
const tempMinAccepted = 15.0;
const tempMaxAccepted = 40.0;
const criticalSoil = 20;

const maxPumpTime = Duration(seconds: 15);
const pumpRestTime = Duration(seconds: 60);
const quickIrrigationTime = Duration(seconds: 3);

const windowClosed = 0;
const windowOpen = 90;
const windowMax = 180;

Future<void> main(List<String> args) async {
  final options = _Options.parse(args);
  if (options == null) {
    stdout.writeln(_usage);
    exit(64);
  }

  final environment = Environment()..applyScenario(options.scenario);
  final board = Board(environment);
  final cloud = options.dryRun ? null : await Cloud.fromEnvFile(options.envPath);

  final simulator = Simulator(board, environment, cloud);
  simulator.start();

  stdout.writeln(
    '[SIM] Estufa simulada no cenário "${options.scenario}"'
    '${cloud == null ? ' (sem envio ao Supabase)' : ''}. '
    'Digite AJUDA ou SIM AJUDA; Ctrl+C sai.',
  );

  // Terminal faz o papel do Monitor Serial
  stdin
      .transform(utf8.decoder)
      .transform(const LineSplitter())
      .listen(simulator.handleConsoleLine);

  ProcessSignal.sigint.watch().listen((_) {
    simulator.stop();
    stdout.writeln('\n[SIM] Encerrado.');
    exit(0);
  });
}

const _usage = '''
Uso: dart run tools/simulador_esp32.dart [opções]

  --env <arquivo>     credenciais do Supabase (padrão: app/env.json)
  --cenario <nome>    normal, quente (passa do limite de temperatura) ou seco (solo seca rápido)
  --sem-envio         roda só no terminal, sem ler nem gravar no Supabase''';

class _Options {
  const _Options(this.envPath, this.scenario, this.dryRun);

  final String envPath;
  final String scenario;
  final bool dryRun;

  static _Options? parse(List<String> args) {
    var envPath = 'app/env.json';
    var scenario = 'normal';
    var dryRun = false;

    for (var i = 0; i < args.length; i++) {
      switch (args[i]) {
        case '--env' when i + 1 < args.length:
          envPath = args[++i];
        case '--cenario' when i + 1 < args.length:
          scenario = args[++i];
        case '--sem-envio':
          dryRun = true;
        default:
          return null;
      }
    }
    if (!Environment.scenarios.contains(scenario)) return null;
    return _Options(envPath, scenario, dryRun);
  }
}

/// Ambiente físico da estufa: o que os sensores leriam.
class Environment {
  static const scenarios = ['normal', 'quente', 'seco'];

  final _random = Random();

  double ambientTemperature = 25.5;
  double soilDryingPerSecond = 0.15;

  double temperature = 25.5;
  double airHumidity = 60;
  double soilMoisture = 42;

  bool dhtFails = false;
  bool soilFails = false;

  void applyScenario(String scenario) {
    switch (scenario) {
      case 'quente':
        ambientTemperature = 30.5;
        soilDryingPerSecond = 0.15;
      case 'seco':
        ambientTemperature = 25.5;
        soilDryingPerSecond = 0.5;
      default:
        ambientTemperature = 25.5;
        soilDryingPerSecond = 0.15;
    }
  }

  double _noise(double amplitude) => (_random.nextDouble() - 0.5) * amplitude;

  // Avança um segundo de "física" com os atuadores atuais
  void step({
    required bool pumpOn,
    required bool coolerOn,
    required int windowAngle,
  }) {
    final targetTemperature =
        ambientTemperature +
        1.5 -
        (coolerOn ? 3 : 0) -
        windowAngle / windowMax * 1.5;
    temperature += (targetTemperature - temperature) * 0.05 + _noise(0.1);

    final targetHumidity = 62.0 - (coolerOn ? 6 : 0) + (pumpOn ? 5 : 0);
    airHumidity += (targetHumidity - airHumidity) * 0.05 + _noise(0.4);
    airHumidity = airHumidity.clamp(0, 100);

    soilMoisture += pumpOn ? 1.5 : -soilDryingPerSecond;
    soilMoisture = soilMoisture.clamp(0, 100);
  }

  // LDR acompanha a hora do dia: escuro à noite, pico ao meio-dia
  int luminosity(DateTime now) {
    final hour = now.hour + now.minute / 60;
    final daylight = hour < 6 || hour > 18 ? 0.0 : sin((hour - 6) / 12 * pi);
    return (5 + daylight * 88 + _noise(4)).round().clamp(0, 100);
  }
}

/// Estado e regras do firmware, na mesma ordem do loop() do .ino.
class Board {
  Board(this.environment);

  final Environment environment;

  double temperature = 0;
  double airHumidity = 0;
  int soilMoisture = 0;
  int luminosity = 0;

  bool autoMode = true;
  bool safetyOn = true;
  bool pumpOn = false;
  bool ventilating = false;
  bool tempSensorOk = true;
  bool soilSensorOk = false;
  bool quickIrrigation = false;
  bool quickIrrigationRest = false;
  bool maxVentilation = false;
  bool ecoMode = false;
  int windowAngle = windowClosed;

  int soilMin = defaultSoilMin;
  double tempMax = defaultTempMax;
  String profile = defaultProfile;
  bool reloadConfig = true;

  DateTime? pumpOnAt;
  DateTime? pumpOffAt;

  void tick(DateTime now) {
    environment.step(
      pumpOn: pumpOn,
      coolerOn: ventilating,
      windowAngle: windowAngle,
    );
    readSensors(now);

    if (autoMode) {
      controlIrrigation(now);
      controlVentilation();
    }
    if (ecoMode && pumpOn && soilMoisture >= criticalSoil) {
      pumpOff(now);
    }
    pumpProtection(now);
  }

  void readSensors(DateTime now) {
    tempSensorOk = !environment.dhtFails;
    // Com falha, guarda o último valor bom (como o firmware)
    if (tempSensorOk) {
      temperature = environment.temperature;
      airHumidity = environment.airHumidity;
    }

    soilSensorOk = !environment.soilFails;
    if (soilSensorOk) {
      soilMoisture = environment.soilMoisture.round();
    } else if (autoMode && pumpOn) {
      log('[ALERTA] Falha no sensor de solo -> bomba desligada');
      pumpOff(now);
    }

    luminosity = environment.luminosity(now);
  }

  void controlIrrigation(DateTime now) {
    if (!soilSensorOk) {
      if (pumpOn) {
        log('[ALERTA] Falha no sensor de solo -> bomba desligada');
        pumpOff(now);
      }
      return;
    }
    if (inQuickIrrigationRest(now)) return;
    if (ecoMode && soilMoisture >= criticalSoil) return;
    if (quickIrrigation) return;
    final activation = ecoMode ? criticalSoil : soilMin;

    if (safetyOn) {
      if (!pumpOn && soilMoisture < activation) {
        if (pumpOffAt == null || now.difference(pumpOffAt!) >= pumpRestTime) {
          log('[AUTO] Solo seco -> bomba ligada');
          pumpOnNow(now);
        }
      } else if (pumpOn && soilMoisture >= soilMin + soilHysteresis) {
        log('[AUTO] Solo umido -> bomba desligada');
        pumpOff(now);
      }
    } else {
      if (!pumpOn && soilMoisture < activation) {
        log('[AUTO/SEC OFF] Solo seco -> bomba ligada');
        pumpOnNow(now);
      } else if (pumpOn && soilMoisture >= activation) {
        log('[AUTO/SEC OFF] Solo umido -> bomba desligada');
        pumpOff(now);
      }
    }
  }

  void pumpProtection(DateTime now) {
    final onFor = pumpOnAt == null ? Duration.zero : now.difference(pumpOnAt!);
    if (quickIrrigation && pumpOn && onFor >= quickIrrigationTime) {
      log('[IRRIGAR] Pulso concluido -> bomba desligada');
      pumpOff(now);
    }
    if (safetyOn && pumpOn && onFor >= maxPumpTime) {
      log('[SEGURANCA] Tempo maximo atingido -> bomba desligada');
      pumpOff(now);
    }
  }

  void controlVentilation() {
    if (ecoMode || maxVentilation) return;
    if (!ventilating && temperature >= tempMax) {
      log('[AUTO] Temperatura alta -> cooler ON + janela aberta');
      ventilationOn();
    } else if (ventilating && temperature <= tempMax - tempHysteresis) {
      log('[AUTO] Temperatura normal -> cooler OFF + janela fechada');
      ventilationOff();
    }
  }

  void pumpOnNow(DateTime now) {
    if (pumpOn) return;
    pumpOn = true;
    pumpOnAt = now;
  }

  void pumpOff(DateTime now) {
    if (!pumpOn) return;
    pumpOn = false;
    if (quickIrrigation) quickIrrigationRest = true;
    quickIrrigation = false;
    pumpOffAt = now;
  }

  bool inQuickIrrigationRest(DateTime now) {
    if (!quickIrrigationRest) return false;
    if (now.difference(pumpOffAt!) >= pumpRestTime) {
      quickIrrigationRest = false;
      return false;
    }
    return true;
  }

  void ventilationOn() {
    windowAngle = windowOpen;
    ventilating = true;
    maxVentilation = false;
  }

  void ventilationOff() {
    windowAngle = windowClosed;
    ventilating = false;
    maxVentilation = false;
  }

  // Mesmos textos e regras do interpretarComando() do firmware
  void interpretCommand(String raw, DateTime now) {
    final cmd = raw.trim().toUpperCase();

    if (cmd == 'STATUS') {
      log(statusReport());
    } else if (cmd == 'CALIBRAR') {
      log('>> Simulador: sem ADC para calibrar.');
    } else if (cmd == 'AUTO') {
      autoMode = true;
      reloadConfig = true;
      maxVentilation = false;
      windowAngle = ventilating ? windowOpen : windowClosed;
      log('>> Modo AUTOMATICO ativado');
    } else if (cmd == 'MANUAL') {
      autoMode = false;
      log('>> Modo MANUAL ativado');
    } else if (cmd == 'SEC ON') {
      safetyOn = true;
      log('>> Seguranca da bomba LIGADA');
    } else if (cmd == 'SEC OFF') {
      safetyOn = false;
      log('>> Seguranca da bomba DESLIGADA');
    } else if (cmd == 'BOMBA ON') {
      if (autoMode) return _autoModeWarning();
      if (inQuickIrrigationRest(now)) {
        return log('!! Ignorado: bomba em descanso apos IRRIGAR.');
      }
      if (ecoMode && soilMoisture >= criticalSoil) {
        return log('!! Ignorado: irrigacao nao critica suspensa em ECO.');
      }
      if (quickIrrigation) return log('!! Aguarde o fim da irrigacao rapida.');
      pumpOnNow(now);
      log('>> Bomba LIGADA (manual)');
    } else if (cmd == 'BOMBA OFF') {
      if (autoMode && !quickIrrigation) return _autoModeWarning();
      pumpOff(now);
      log('>> Bomba DESLIGADA');
    } else if (cmd == 'IRRIGAR') {
      if (autoMode && !soilSensorOk) {
        return log('!! Ignorado: falha no sensor de solo.');
      }
      if (ecoMode && soilMoisture >= criticalSoil) {
        return log('!! Ignorado: irrigacao nao critica suspensa em ECO.');
      }
      if (pumpOn) return log('!! Ignorado: bomba ja esta ligada.');
      final resting =
          pumpOffAt != null && now.difference(pumpOffAt!) < pumpRestTime;
      if (inQuickIrrigationRest(now) || resting) {
        return log('!! Ignorado: bomba em descanso.');
      }
      pumpOnNow(now);
      quickIrrigation = true;
      log('>> Irrigacao rapida iniciada (3 s)');
    } else if (cmd == 'VENT ON') {
      if (autoMode) return _autoModeWarning();
      if (ecoMode) return log('!! Ignorado: desative ECO para abrir a janela.');
      ventilationOn();
      log('>> Cooler LIGADO e janela ABERTA (manual)');
    } else if (cmd == 'VENT OFF') {
      if (autoMode) return _autoModeWarning();
      ventilationOff();
      log('>> Cooler DESLIGADO e janela FECHADA (manual)');
    } else if (cmd.startsWith('JANELA ')) {
      if (autoMode) return _autoModeWarning();
      if (ecoMode) return log('!! Ignorado: desative ECO para abrir a janela.');
      final value = cmd.substring(7);
      final angle = RegExp(r'^\d{1,3}$').hasMatch(value)
          ? int.parse(value)
          : null;
      if (angle == null || angle > windowMax) {
        return log('!! Use JANELA com angulo de 0 a 180.');
      }
      maxVentilation = false;
      windowAngle = angle;
      log('>> Janela em $windowAngle graus');
    } else if (cmd == 'VENTMAX ON') {
      if (ecoMode) {
        return log('!! Ignorado: desative ECO para ventilacao maxima.');
      }
      ventilationOn();
      windowAngle = windowMax;
      maxVentilation = true;
      log('>> Ventilacao maxima LIGADA');
    } else if (cmd == 'VENTMAX OFF') {
      ventilationOff();
      log('>> Ventilacao maxima DESLIGADA');
    } else if (cmd == 'ECO ON') {
      ecoMode = true;
      ventilationOff();
      if (pumpOn && soilMoisture >= criticalSoil) pumpOff(now);
      log('>> Modo economico LIGADO');
    } else if (cmd == 'ECO OFF') {
      ecoMode = false;
      log('>> Modo economico DESLIGADO');
    } else if (cmd == 'AJUDA' || cmd == 'HELP' || cmd == '?') {
      log(
        'STATUS, CALIBRAR, AUTO, MANUAL, SEC ON/OFF, BOMBA ON/OFF, IRRIGAR, '
        'VENT ON/OFF, JANELA N, VENTMAX ON/OFF, ECO ON/OFF',
      );
    } else {
      log('Comando invalido: $cmd');
    }
  }

  void _autoModeWarning() {
    log('!! Ignorado: a estufa esta em modo AUTOMATICO.');
    log('   Envie MANUAL antes de controlar os atuadores.');
  }

  // Igual a aplicarLimites(): ignora fora da faixa aceita
  void applyLimits(int newSoilMin, double newTempMax, String newProfile) {
    final valid =
        newSoilMin >= soilMinAccepted &&
        newSoilMin <= soilMaxAccepted &&
        newTempMax >= tempMinAccepted &&
        newTempMax <= tempMaxAccepted;
    if (!valid) {
      return log('[CONFIG] Limites fora da faixa aceita - ignorados');
    }
    if (newSoilMin == soilMin &&
        newTempMax == tempMax &&
        newProfile == profile) {
      return;
    }
    soilMin = newSoilMin;
    tempMax = newTempMax;
    profile = newProfile;
    log(
      '[CONFIG] Novos limites: solo $soilMin %, temperatura '
      '${tempMax.toStringAsFixed(1)} C, perfil $profile',
    );
  }

  // Mesmo formato do montarJson()
  Map<String, Object?> toJson() {
    final alert = switch ((tempSensorOk, soilSensorOk)) {
      (false, false) => 'falha_dht_solo',
      (false, true) => 'falha_dht',
      (true, false) => 'falha_solo',
      (true, true) => null,
    };
    return {
      'temperatura': tempSensorOk ? _round1(temperature) : null,
      'umidadeAr': tempSensorOk ? _round1(airHumidity) : null,
      'umidadeSolo': soilSensorOk ? soilMoisture : null,
      'alerta': alert,
      'luminosidade': luminosity,
      'bomba': pumpOn,
      'cooler': ventilating,
      'janela': windowAngle > 0 ? 'aberta' : 'fechada',
      'anguloJanela': windowAngle,
      'irrigacaoRapida': quickIrrigation,
      'ventilacaoMaxima': maxVentilation,
      'modoEconomico': ecoMode,
      'modo': autoMode ? 'AUTO' : 'MANUAL',
      'seguranca': safetyOn,
    };
  }

  String statusReport() =>
      '[STATUS] ${autoMode ? 'AUTO' : 'MANUAL'} · '
      '${_round1(temperature)} C · ar ${_round1(airHumidity)} % · '
      'solo $soilMoisture % · luz $luminosity % · '
      'bomba ${pumpOn ? 'ON' : 'off'} · cooler ${ventilating ? 'ON' : 'off'} · '
      'janela $windowAngle° · ${ecoMode ? 'ECO · ' : ''}'
      '${maxVentilation ? 'VENTMAX · ' : ''}'
      'limites $soilMin %/${tempMax.toStringAsFixed(1)} C ($profile)';

  static double _round1(double value) => (value * 10).round() / 10;
}

void log(String message) {
  final now = DateTime.now();
  final time =
      '${now.hour.toString().padLeft(2, '0')}:'
      '${now.minute.toString().padLeft(2, '0')}:'
      '${now.second.toString().padLeft(2, '0')}';
  stdout.writeln('$time $message');
}

/// REST do Supabase, com os mesmos endpoints que o firmware chama.
class Cloud {
  Cloud(this._baseUrl, this._key);

  final String _baseUrl;
  final String _key;
  final _client = HttpClient();

  static Future<Cloud> fromEnvFile(String path) async {
    final file = File(path);
    if (!file.existsSync()) {
      stderr.writeln(
        '[SIM] Não achei $path. Copie app/env.example.json para app/env.json '
        'ou use --env <arquivo>.',
      );
      exit(66);
    }
    final env = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
    final url = env['SUPABASE_URL'] as String?;
    final key = env['SUPABASE_KEY'] as String?;
    if (url == null || key == null || url.isEmpty || key.isEmpty) {
      stderr.writeln('[SIM] $path precisa de SUPABASE_URL e SUPABASE_KEY.');
      exit(65);
    }
    return Cloud(url, key);
  }

  Future<(int, String)> _request(
    String method,
    String path, {
    Object? body,
  }) async {
    final request = await _client.openUrl(
      method,
      Uri.parse('$_baseUrl/rest/v1/$path'),
    );
    request.headers.set('apikey', _key);
    if (body != null) {
      request.headers.contentType = ContentType.json;
      request.headers.set('Prefer', 'return=minimal');
      request.write(jsonEncode(body));
    }
    final response = await request.close();
    final text = await response.transform(utf8.decoder).join();
    return (response.statusCode, text);
  }

  Future<void> sendReading(Map<String, Object?> reading) async {
    final (code, body) = await _request('POST', 'leituras', body: reading);
    if (code != 201) log('[ENVIO] erro HTTP $code $body');
  }

  // Comando pendente mais antigo; já marca como executado, como o firmware
  Future<String?> takeNextCommand() async {
    final (code, body) = await _request(
      'GET',
      'comandos?executado=eq.false&order=id.asc&limit=1&select=id,comando',
    );
    if (code != 200) return null;
    final rows = jsonDecode(body) as List<dynamic>;
    if (rows.isEmpty) return null;

    final row = rows.first as Map<String, dynamic>;
    await _request(
      'PATCH',
      'comandos?id=eq.${row['id']}',
      body: {'executado': true},
    );
    return row['comando'] as String?;
  }

  Future<Map<String, dynamic>?> fetchConfig() async {
    final (code, body) = await _request(
      'GET',
      'config?id=eq.1&select=limiteUmidadeSoloMin,limiteTemperaturaMax,perfil',
    );
    if (code != 200) return null;
    final rows = jsonDecode(body) as List<dynamic>;
    return rows.isEmpty ? null : rows.first as Map<String, dynamic>;
  }

  void close() => _client.close(force: true);
}

/// Relógio do loop(): sensores a cada 1 s, comandos a cada 2 s,
/// config a cada 15 s e envio a cada 10 s (30 s em ECO).
class Simulator {
  Simulator(this.board, this.environment, this.cloud);

  final Board board;
  final Environment environment;
  final Cloud? cloud;

  Timer? _timer;
  DateTime? _lastSend;
  DateTime? _lastCommandPoll;
  DateTime? _lastConfigRead;

  // Evita sobrepor requisições quando a rede está lenta
  bool _sending = false;
  bool _polling = false;
  bool _readingConfig = false;

  // "Wi-Fi" desligado pelo SIM PAUSA: a estufa segue local, sem nuvem
  bool _offline = false;

  void start() {
    board.readSensors(DateTime.now());
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _loop());
  }

  void stop() {
    _timer?.cancel();
    cloud?.close();
  }

  bool _due(DateTime? last, Duration interval, DateTime now) =>
      last == null || now.difference(last) >= interval;

  void _loop() {
    final now = DateTime.now();
    board.tick(now);
    if (_offline) return;

    final interval = board.ecoMode ? ecoSendInterval : sendInterval;
    if (_due(_lastSend, interval, now)) {
      _lastSend = now;
      unawaited(_send());
    }
    if (_due(_lastCommandPoll, commandInterval, now)) {
      _lastCommandPoll = now;
      unawaited(_pollCommand());
    }
    if (board.reloadConfig || _due(_lastConfigRead, configInterval, now)) {
      _lastConfigRead = now;
      board.reloadConfig = false;
      unawaited(_readConfig());
    }
  }

  Future<void> _guard(
    bool Function() isBusy,
    void Function(bool) setBusy,
    Future<void> Function() action,
  ) async {
    if (isBusy()) return;
    setBusy(true);
    try {
      await action();
    } on Object catch (error) {
      log('[REDE] $error');
    } finally {
      setBusy(false);
    }
  }

  Future<void> _send() => _guard(() => _sending, (v) => _sending = v, () async {
    final reading = board.toJson();
    log('[ENVIO] ${board.statusReport()}');
    await cloud?.sendReading(reading);
  });

  Future<void> _pollCommand() =>
      _guard(() => _polling, (v) => _polling = v, () async {
        final command = await cloud?.takeNextCommand();
        if (command == null) return;
        log('[APP] $command');
        board.interpretCommand(command, DateTime.now());
      });

  Future<void> _readConfig() =>
      _guard(() => _readingConfig, (v) => _readingConfig = v, () async {
        final config = await cloud?.fetchConfig();
        if (config == null) return;
        board.applyLimits(
          (config['limiteUmidadeSoloMin'] as num).toInt(),
          (config['limiteTemperaturaMax'] as num).toDouble(),
          config['perfil'] as String? ?? defaultProfile,
        );
      });

  void handleConsoleLine(String line) {
    final cmd = line.trim().toUpperCase();
    if (cmd.isEmpty) return;
    if (cmd.startsWith('SIM')) return _handleSimCommand(cmd);
    board.interpretCommand(cmd, DateTime.now());
  }

  void _handleSimCommand(String cmd) {
    switch (cmd) {
      case 'SIM NORMAL' || 'SIM QUENTE' || 'SIM SECO':
        environment.applyScenario(cmd.substring(4).toLowerCase());
        log('[SIM] Cenário ${cmd.substring(4).toLowerCase()}');
      case 'SIM FALHA DHT':
        environment.dhtFails = true;
        log('[SIM] DHT com falha (envia temperatura null e alerta)');
      case 'SIM FALHA SOLO':
        environment.soilFails = true;
        log('[SIM] Sensor de solo com falha');
      case 'SIM SENSORES OK':
        environment
          ..dhtFails = false
          ..soilFails = false;
        log('[SIM] Sensores normais');
      case 'SIM PAUSA':
        _offline = true;
        log('[SIM] Wi-Fi cortado: o app deve mostrar SEM SINAL');
      case 'SIM VOLTA':
        _offline = false;
        log('[SIM] Wi-Fi de volta');
      default:
        log(
          '[SIM] Comandos: SIM NORMAL | SIM QUENTE | SIM SECO | '
          'SIM FALHA DHT | SIM FALHA SOLO | SIM SENSORES OK | '
          'SIM PAUSA | SIM VOLTA',
        );
    }
  }
}
