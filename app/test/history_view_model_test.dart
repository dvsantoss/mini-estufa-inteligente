import 'package:estufa/data/repositories/config_repository.dart';
import 'package:estufa/data/repositories/reading_repository.dart';
import 'package:estufa/domain/models/config.dart';
import 'package:estufa/domain/models/failures.dart';
import 'package:estufa/domain/models/reading.dart';
import 'package:estufa/ui/history/history_metric.dart';
import 'package:estufa/ui/history/history_range.dart';
import 'package:estufa/ui/history/history_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeReadingRepository implements ReadingRepository {
  _FakeReadingRepository(this.readings);

  final List<Reading> readings;
  final requested = <DateTime>[];
  Object? failure;

  @override
  Reading? get latest => null;

  @override
  Stream<Reading?> watchLatest() => const Stream.empty();

  @override
  Future<List<Reading>> fetchSince(DateTime since) async {
    requested.add(since);
    if (failure case final failure?) throw failure;
    return readings;
  }
}

class _FakeConfigRepository implements ConfigRepository {
  static const config = Config(
    soilMoistureMin: 50,
    temperatureMax: 30,
    profile: 'Mudas',
  );

  @override
  Stream<Config> watchSaved() => Stream.value(config);

  @override
  Future<Config?> fetch() async => config;

  @override
  Future<void> save(Config config) async {}
}

Reading _reading(
  int minute, {
  int hour = 14,
  required double temperature,
  required int soil,
}) => Reading.fromMap({
  'created_at': DateTime(2026, 12, 15, hour, minute).toUtc().toIso8601String(),
  'temperatura': temperature,
  'umidadeSolo': soil,
  'bomba': soil < 35,
});

void main() {
  late DateTime now;
  late _FakeReadingRepository repository;
  late HistoryViewModel viewModel;

  setUp(() {
    now = DateTime(2026, 12, 15, 14, 40);
    repository = _FakeReadingRepository([
      _reading(0, hour: 12, temperature: 30, soil: 50),
      _reading(30, temperature: 26, soil: 40),
      _reading(35, temperature: 28, soil: 30),
    ]);
    viewModel = HistoryViewModel(
      repository,
      _FakeConfigRepository(),
      clock: () => now,
    );
  });

  test('busca as 24 h e começa no gráfico recente', () async {
    await viewModel.load();

    expect(repository.requested, [DateTime(2026, 12, 14, 15)]);
    expect(viewModel.range, HistoryRange.recent);
    expect(viewModel.summary!.average, 27);
    expect(viewModel.events.single.description, 'Bomba ligou · solo 30%');
    expect(viewModel.error, isNull);
  });

  test('trocar a métrica recalcula sem buscar de novo', () async {
    await viewModel.load();
    viewModel.selectMetric(HistoryMetric.solo);

    expect(viewModel.summary!.average, 35);
    expect(repository.requested, hasLength(1));
  });

  test('24 h inclui as leituras antigas sem buscar de novo', () async {
    await viewModel.load();
    viewModel.selectRange(HistoryRange.day);

    expect(viewModel.summary!.average, 28);
    expect(repository.requested, hasLength(1));
  });

  test('só recarrega quando os dados passam de 1 min', () async {
    await viewModel.loadIfStale();
    now = now.add(const Duration(seconds: 30));
    await viewModel.loadIfStale();
    expect(repository.requested, hasLength(1));

    now = now.add(const Duration(minutes: 1));
    await viewModel.loadIfStale();
    expect(repository.requested, hasLength(2));
  });

  test('falha do banco vira mensagem em pt-br', () async {
    repository.failure = const DataFailure('timeout');
    await viewModel.load();

    expect(viewModel.error, 'Não foi possível carregar o histórico: timeout');
    expect(viewModel.isLoading, isFalse);
    expect(viewModel.hasData, isFalse);
  });

  test('pega os limites gravados no repositório de config', () async {
    viewModel.start();
    await Future<void>.delayed(Duration.zero);

    expect(viewModel.config.profile, 'Mudas');
    viewModel.dispose();
  });
}
