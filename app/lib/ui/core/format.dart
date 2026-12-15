// Número com vírgula decimal, sem casa quando é inteiro (ex.: 28 → "28", 27.5 → "27,5")
String formatDecimal(num value) {
  if (value == value.roundToDouble()) return value.round().toString();
  return value.toStringAsFixed(1).replaceAll('.', ',');
}
