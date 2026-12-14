enum GreenhouseCommand {
  auto('AUTO'),
  manual('MANUAL'),
  safetyOn('SEC ON'),
  safetyOff('SEC OFF'),
  pumpOn('BOMBA ON'),
  pumpOff('BOMBA OFF'),
  ventilationOn('VENT ON'),
  ventilationOff('VENT OFF'),
  status('STATUS');

  const GreenhouseCommand(this.text);

  // Texto aceito por interpretarComando() no firmware
  final String text;
}
