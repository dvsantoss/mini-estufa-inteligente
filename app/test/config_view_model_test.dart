import 'package:estufa/data/repositories/command_repository.dart';
import 'package:estufa/data/repositories/config_repository.dart';
import 'package:estufa/data/repositories/reading_repository.dart';
import 'package:estufa/domain/models/command_entry.dart';
import 'package:estufa/domain/models/config.dart';
import 'package:estufa/domain/models/greenhouse_command.dart';
import 'package:estufa/domain/models/growth_profile.dart';
import 'package:estufa/domain/models/reading.dart';
import 'package:estufa/ui/settings/config_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeConfigRepository implements ConfigRepository {
  Config? stored = const Config(
    soilMoistureMin: 35,
    temperatureMax: 28,
    profile: 'Personalizado',
  );
  bool failOnSave = false;

  @override
  Stream<Config> watchSaved() => const Stream.empty();

  @override
  Future<Config?> fetch() async => stored;

  @override
  Future<void> save(Config config) async {
    if (failOnSave) throw Exception('sem rede');
    stored = config;
  }
}

class _FakeCommandRepository implements CommandRepository {
  bool fails = false;
  final sent = <String>[];

  @override
  Future<void> send(GreenhouseCommand command) async {
    if (fails) throw Exception('sem rede');
    sent.add(command.text);
  }

  @override
  Future<void> sendWindow(int angle) async => sent.add('JANELA $angle');

  @override
  Stream<List<CommandEntry>> watchRecent({int limit = 4}) =>
      const Stream.empty();
}

class _FakeReadingRepository implements ReadingRepository {
  @override
  Reading? get latest => null;

  @override
  Stream<Reading?> watchLatest() => const Stream.empty();

  @override
  Future<List<Reading>> fetchSince(DateTime since) async => const [];
}

void main() {
  late _FakeConfigRepository repository;
  late _FakeCommandRepository commands;
  late ConfigViewModel viewModel;

  setUp(() async {
    repository = _FakeConfigRepository();
    commands = _FakeCommandRepository();
    viewModel = ConfigViewModel(repository, commands, _FakeReadingRepository());
    await viewModel.load();
  });

  test('arredonda a temperatura para meio grau', () {
    viewModel.setTemperatureMax(27.83);
    expect(viewModel.temperatureMax, 28);

    viewModel.setTemperatureMax(27.74);
    expect(viewModel.temperatureMax, 27.5);
  });

  test('reconhece o perfil quando os sliders batem com ele', () {
    viewModel.setSoilMoistureMin(45);
    viewModel.setTemperatureMax(28.1);
    expect(viewModel.profile, GrowthProfile.hortalicas.label);
  });

  test('salvar grava a config e coloca a estufa em AUTO', () async {
    viewModel.selectProfile(GrowthProfile.suculentas);
    expect(viewModel.hasChanges, isTrue);
    expect(viewModel.saved.profile, 'Personalizado');

    await viewModel.save();
    expect(viewModel.saved.profile, 'Suculentas');
    expect(viewModel.hasChanges, isFalse);
    expect(commands.sent, ['AUTO']);
    expect(viewModel.lastError, isNull);
  });

  test('falha ao salvar mantém a config anterior e não envia AUTO', () async {
    repository.failOnSave = true;
    viewModel.selectProfile(GrowthProfile.mudas);

    await viewModel.save();
    expect(viewModel.lastError, 'Não foi possível salvar os limites.');
    expect(viewModel.saved.profile, 'Personalizado');
    expect(commands.sent, isEmpty);
  });

  test('salvou mas o AUTO falhou: avisa sem desfazer a config', () async {
    commands.fails = true;
    viewModel.selectProfile(GrowthProfile.mudas);

    await viewModel.save();
    expect(viewModel.saved.profile, GrowthProfile.mudas.label);
    expect(viewModel.lastError, startsWith('Limites salvos'));
    expect(viewModel.isSaving, isFalse);
  });
}
