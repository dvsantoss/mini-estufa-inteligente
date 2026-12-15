/// Janela do gráfico: 24 barras de 1 min (estufa recém-ligada) ou de 1 h.
enum HistoryRange {
  recent('AGORA', 'Últimos 24 minutos', Duration(minutes: 1)),
  day('24 H', 'Últimas 24 horas', Duration(hours: 1));

  const HistoryRange(this.label, this.subtitle, this.barDuration);

  static const barCount = 24;

  final String label;
  final String subtitle;
  final Duration barDuration;

  /// Início da janela, alinhado ao minuto/hora cheia, para a última barra ser a atual.
  DateTime windowStart(DateTime now) {
    final current = switch (this) {
      recent => DateTime(now.year, now.month, now.day, now.hour, now.minute),
      day => DateTime(now.year, now.month, now.day, now.hour),
    };
    return current.subtract(barDuration * (barCount - 1));
  }

  // Ex.: "14h" ou "14:05"
  String axisLabel(DateTime time) {
    String twoDigits(int value) => value.toString().padLeft(2, '0');
    return switch (this) {
      recent => '${twoDigits(time.hour)}:${twoDigits(time.minute)}',
      day => '${twoDigits(time.hour)}h',
    };
  }
}
