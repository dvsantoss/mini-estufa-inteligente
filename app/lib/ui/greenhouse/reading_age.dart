/// Formata há quanto tempo a leitura foi feita, em pt-br.
///
/// Fica fora da View para poder ser testada sem widget.
String formatReadingAge(DateTime? createdAt, DateTime now) {
  if (createdAt == null) return '';
  final elapsed = now.difference(createdAt);

  // Relógio levemente adiantado: trata como "agora".
  if (elapsed.isNegative) return 'agora';

  if (elapsed.inSeconds < 60) {
    final seconds = elapsed.inSeconds;
    return seconds <= 1 ? 'há 1 s' : 'há $seconds s';
  }

  if (elapsed.inMinutes < 60) {
    final minutes = elapsed.inMinutes;
    return minutes == 1 ? 'há 1 min' : 'há $minutes min';
  }

  final hours = elapsed.inHours;
  return hours == 1 ? 'há 1 h' : 'há $hours h';
}

/// Limite a partir do qual a estufa é considerada sem sinal.
///
/// O ESP32 envia a cada 10 s (`INTERVALO_ENVIO`); passou disso, a leitura
/// mostrada já está velha.
const offlineThreshold = Duration(seconds: 30);

/// Verdadeiro quando não há leitura ou a última é mais antiga que [threshold].
bool isStale(
  DateTime? createdAt,
  DateTime now, {
  Duration threshold = offlineThreshold,
}) {
  if (createdAt == null) return true;
  return now.difference(createdAt) > threshold;
}
