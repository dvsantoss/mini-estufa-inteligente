import 'dart:async';

import 'package:estufa/data/repositories/config_repository.dart';
import 'package:estufa/data/repositories/reading_repository.dart';
import 'package:estufa/data/services/config_service.dart';
import 'package:estufa/data/services/reading_service.dart';
import 'package:estufa/domain/models/config.dart';
import 'package:estufa/domain/models/failures.dart';
import 'package:estufa/domain/models/reading.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeReadingService implements ReadingService {
  int listens = 0;
  int cancels = 0;
  late StreamController<List<Map<String, dynamic>>> rows;
  Object? fetchFailure;

  @override
  Stream<List<Map<String, dynamic>>> watchLatest() {
    rows = StreamController(
      onListen: () => listens++,
      onCancel: () => cancels++,
    );
    return rows.stream;
  }

  @override
  Future<List<Map<String, dynamic>>> fetchSince(DateTime since) async {
    if (fetchFailure case final failure?) throw failure;
    return const [];
  }
}

class _FakeConfigService implements ConfigService {
  Map<String, dynamic>? row = {'perfil': 'Mudas'};

  @override
  Future<Map<String, dynamic>?> fetch() async => row;

  @override
  Future<void> update(Map<String, dynamic> row) async => this.row = row;
}

Future<void> _flush() => Future<void>.delayed(Duration.zero);

void main() {
  group('ReadingRepository', () {
    late _FakeReadingService service;
    late ReadingRepository repository;

    setUp(() {
      service = _FakeReadingService();
      repository = ReadingRepository(service);
    });

    test('várias telas dividem um só canal do Realtime', () async {
      final first = <Reading?>[];
      final second = <Reading?>[];
      final a = repository.watchLatest().listen(first.add);
      final b = repository.watchLatest().listen(second.add);

      service.rows.add([
        {'modo': 'AUTO'},
      ]);
      await _flush();

      expect(service.listens, 1);
      expect(first.single?.mode, second.single?.mode);
      expect(repository.latest, isNotNull);

      await a.cancel();
      await b.cancel();
    });

    test('quem chega depois recebe a última leitura na hora', () async {
      final early = repository.watchLatest().listen((_) {});
      service.rows.add([
        {'modo': 'MANUAL'},
      ]);
      await _flush();

      final late = <Reading?>[];
      final sub = repository.watchLatest().listen(late.add);
      await _flush();

      expect(late, hasLength(1));
      expect(late.single, same(repository.latest));

      await early.cancel();
      await sub.cancel();
    });

    test('sem ouvintes fecha o canal e esquece a leitura', () async {
      final sub = repository.watchLatest().listen((_) {});
      service.rows.add([
        {'modo': 'AUTO'},
      ]);
      await _flush();

      await sub.cancel();
      expect(service.cancels, 1);
      expect(repository.latest, isNull);

      // Novo login abre um canal novo
      final again = repository.watchLatest().listen((_) {});
      expect(service.listens, 2);
      await again.cancel();
    });

    test('erro do Supabase chega como DataFailure', () async {
      final errors = <Object>[];
      final sub = repository.watchLatest().listen((_) {}, onError: errors.add);
      service.rows.addError(const PostgrestException(message: 'sem permissão'));
      await _flush();

      expect(errors.single, isA<DataFailure>());
      expect((errors.single as DataFailure).detail, 'sem permissão');
      await sub.cancel();

      service.fetchFailure = const PostgrestException(message: 'timeout');
      expect(
        repository.fetchSince(DateTime(2026)),
        throwsA(
          isA<DataFailure>().having((f) => f.detail, 'detail', 'timeout'),
        ),
      );
    });
  });

  group('ConfigRepository', () {
    test('busca e gravação avisam quem assina a config', () async {
      final repository = ConfigRepository(_FakeConfigService());
      final seen = <String>[];
      final sub = repository.watchSaved().listen((c) => seen.add(c.profile));

      await repository.fetch();
      await repository.save(
        const Config(
          soilMoistureMin: 20,
          temperatureMax: 32,
          profile: 'Suculentas',
        ),
      );
      await _flush();
      expect(seen, ['Mudas', 'Suculentas']);

      // Quem assina depois já recebe a última gravada
      final late = await repository.watchSaved().first;
      expect(late.profile, 'Suculentas');
      await sub.cancel();
    });
  });
}
