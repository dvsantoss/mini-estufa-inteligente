// Saudação manuscrita da tela de login
String greetingFor(DateTime time) => switch (time.hour) {
  >= 5 && < 12 => 'bom dia,',
  >= 12 && < 18 => 'boa tarde,',
  _ => 'boa noite,',
};
