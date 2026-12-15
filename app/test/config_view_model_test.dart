import 'package:estufa/data/repositories/config_repository.dart';
import 'package:estufa/domain/models/config.dart';
import 'package:estufa/domain/models/growth_profile.dart';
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
  Future<Config?> fetch() async => stored;

  @override
  Future<void> save(Config config) async {
    if (failOnSave) throw Exception('sem rede');
    stored = config;
  }
}

void main() {
  late _FakeConfigRepository repository;
  late ConfigViewModel viewModel;

  setUp(() async {
    repository = _FakeConfigRepository();
    viewModel = ConfigViewModel(repository);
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

  test('rascunho não muda a config salva até salvar', () async {
    viewModel.selectProfile(GrowthProfile.suculentas);
    expect(viewModel.hasChanges, isTrue);
    expect(viewModel.saved.profile, 'Personalizado');

    expect(await viewModel.save(), isTrue);
    expect(viewModel.saved.profile, 'Suculentas');
    expect(viewModel.hasChanges, isFalse);
  });

  test('falha ao salvar devolve false e mantém a config anterior', () async {
    repository.failOnSave = true;
    viewModel.selectProfile(GrowthProfile.mudas);

    expect(await viewModel.save(), isFalse);
    expect(viewModel.lastError, isNotNull);
    expect(viewModel.saved.profile, 'Personalizado');
  });
}
