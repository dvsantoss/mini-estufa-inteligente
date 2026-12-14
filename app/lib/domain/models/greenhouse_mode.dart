enum GreenhouseMode {
  auto('AUTO'),
  manual('MANUAL');

  const GreenhouseMode(this.text);

  // Texto enviado pelo ESP32 na coluna "modo"
  final String text;

  static GreenhouseMode? fromText(String? text) {
    for (final mode in values) {
      if (mode.text == text) return mode;
    }
    return null;
  }
}
