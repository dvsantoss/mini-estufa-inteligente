import 'greenhouse_command.dart';
import 'greenhouse_mode.dart';

// Posições da janela usadas pelo firmware (JANELA_FECHADA / JANELA_ABERTA)
const windowClosedAngle = 0;
const windowOpenAngle = 90;

/// O que uma frase de voz pede para a estufa fazer.
sealed class VoiceAction {
  const VoiceAction();

  /// Texto gravado na coluna "comando".
  String get text;

  /// O ESP32 ignora o comando em AUTO.
  bool get requiresManual;

  /// O ESP32 ignora o comando com o modo econômico ligado.
  bool get blockedByEco;
}

final class CommandAction extends VoiceAction {
  const CommandAction(this.command);

  final GreenhouseCommand command;

  static const _manualOnly = {
    GreenhouseCommand.pumpOn,
    GreenhouseCommand.pumpOff,
    GreenhouseCommand.ventilationOn,
    GreenhouseCommand.ventilationOff,
  };

  static const _ecoBlocked = {
    GreenhouseCommand.ventilationOn,
    GreenhouseCommand.ventMaxOn,
  };

  @override
  String get text => command.text;

  @override
  bool get requiresManual => _manualOnly.contains(command);

  @override
  bool get blockedByEco => _ecoBlocked.contains(command);

  @override
  bool operator ==(Object other) =>
      other is CommandAction && other.command == command;

  @override
  int get hashCode => command.hashCode;

  @override
  String toString() => 'CommandAction($text)';
}

final class WindowAction extends VoiceAction {
  const WindowAction(this.angle);

  final int angle;

  @override
  String get text => 'JANELA $angle';

  @override
  bool get requiresManual => true;

  @override
  bool get blockedByEco => true;

  @override
  bool operator ==(Object other) =>
      other is WindowAction && other.angle == angle;

  @override
  int get hashCode => angle.hashCode;

  @override
  String toString() => 'WindowAction($angle)';
}

/// Comandos que o app vai enviar, na ordem, para atender uma frase.
class VoicePlan {
  const VoicePlan({
    required this.actions,
    required this.switchesToManual,
    required this.blockedByEco,
  });

  factory VoicePlan.build(
    VoiceAction action, {
    required GreenhouseMode? mode,
    required bool isEco,
  }) {
    // Sem leitura ainda, assume AUTO (o firmware inicia em AUTO)
    final isAuto = mode != GreenhouseMode.manual;
    final switchesToManual = isAuto && action.requiresManual;

    return VoicePlan(
      actions: [
        if (switchesToManual) const CommandAction(GreenhouseCommand.manual),
        action,
      ],
      switchesToManual: switchesToManual,
      blockedByEco: isEco && action.blockedByEco,
    );
  }

  final List<VoiceAction> actions;
  final bool switchesToManual;
  final bool blockedByEco;
}
