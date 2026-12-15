// Janela: o slider trabalha em % e o servo em graus (0–180)
const windowMaxAngle = 180;

int percentToAngle(double percent) =>
    (percent.clamp(0, 100) * windowMaxAngle / 100).round();

double angleToPercent(int angle) =>
    angle.clamp(0, windowMaxAngle) / windowMaxAngle * 100;

/// Ângulo enviado que ainda não apareceu numa leitura.
///
/// Enquanto pendente, o slider mostra o alvo em vez da leitura antiga; desiste
/// após [timeout] (ex.: o ESP ignorou o comando por estar em ECO).
class PendingWindowAngle {
  const PendingWindowAngle(this.angle, this.sentAt);

  static const timeout = Duration(seconds: 45);

  final int angle;
  final DateTime sentAt;

  bool isSettled(int? readingAngle, DateTime now) =>
      readingAngle == angle || now.difference(sentAt) > timeout;
}
