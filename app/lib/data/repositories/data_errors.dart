import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/models/failures.dart';

/// Troca o erro do banco por [DataFailure]; outros erros passam como estão.
Object toDataFailure(Object error) =>
    error is PostgrestException ? DataFailure(error.message) : error;

Future<T> guardData<T>(Future<T> Function() action) async {
  try {
    return await action();
  } catch (error, stackTrace) {
    Error.throwWithStackTrace(toDataFailure(error), stackTrace);
  }
}
