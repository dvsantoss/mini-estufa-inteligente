import 'package:estufa/domain/models/greenhouse_command.dart';
import 'package:estufa/domain/models/greenhouse_mode.dart';
import 'package:estufa/domain/models/voice_action.dart';
import 'package:estufa/domain/parsers/voice_command_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const parser = VoiceCommandParser();

  void expectPhrases(List<String> phrases, VoiceAction? expected) {
    for (final phrase in phrases) {
      expect(parser.parse(phrase), expected, reason: phrase);
    }
  }

  group('VoiceCommandParser', () {
    test('bomba', () {
      expectPhrases([
        'ligar bomba',
        'Liga a bomba',
        'LIGUE A BOMBA!',
        'ativar a bomba',
        'ligar a bomba de irrigação',
      ], const CommandAction(GreenhouseCommand.pumpOn));
      expectPhrases([
        'desligar bomba',
        'Desliga a bomba.',
        'desative a bomba',
        'para a bomba',
        'parar bomba',
      ], const CommandAction(GreenhouseCommand.pumpOff));
    });

    test('ventilação, com e sem acento', () {
      expectPhrases([
        'ativar ventilação',
        'ativar ventilacao',
        'Liga o cooler',
        'ligar ventilador',
      ], const CommandAction(GreenhouseCommand.ventilationOn));
      expectPhrases([
        'desativar ventilação',
        'desliga ventilação',
        'DESLIGAR O COOLER',
      ], const CommandAction(GreenhouseCommand.ventilationOff));
    });

    test('ventilação máxima', () {
      expectPhrases([
        'ventilação máxima',
        'ligar ventilação máxima',
        'liga a ventilação no máximo',
      ], const CommandAction(GreenhouseCommand.ventMaxOn));
      expectPhrases([
        'desligar ventilação máxima',
      ], const CommandAction(GreenhouseCommand.ventMaxOff));
    });

    test('janela', () {
      expectPhrases([
        'abrir janela',
        'Abre a janela',
      ], const WindowAction(windowOpenAngle));
      expectPhrases([
        'fechar janela',
        'fecha a janela',
      ], const WindowAction(windowClosedAngle));
    });

    test('modos', () {
      expectPhrases([
        'modo automático',
        'Modo Automatico',
        'ativar modo automático',
        'desativar modo manual',
      ], const CommandAction(GreenhouseCommand.auto));
      expectPhrases([
        'modo manual',
        'MANUAL',
        'desativar modo automático',
      ], const CommandAction(GreenhouseCommand.manual));
      expectPhrases([
        'modo econômico',
        'ativar modo economia',
      ], const CommandAction(GreenhouseCommand.ecoOn));
      expectPhrases([
        'desativar modo econômico',
      ], const CommandAction(GreenhouseCommand.ecoOff));
    });

    test('segurança, irrigação e status', () {
      expectPhrases([
        'ligar segurança',
      ], const CommandAction(GreenhouseCommand.safetyOn));
      expectPhrases([
        'desligar seguranca',
      ], const CommandAction(GreenhouseCommand.safetyOff));
      expectPhrases([
        'irrigar',
        'Irriga',
      ], const CommandAction(GreenhouseCommand.irrigate));
      expectPhrases([
        'status',
        'Status da estufa',
        'qual o estado da bomba',
      ], const CommandAction(GreenhouseCommand.status));
    });

    test('frases ambíguas ou sem comando devolvem null', () {
      expectPhrases([
        '',
        'bom dia',
        'bomba',
        'janela',
        'ventilação',
        'segurança',
        'liga a bomba e desliga a ventilação',
        'liga a bomba e a ventilação',
        'parar irrigação',
      ], null);
    });

    test('"para" no meio da frase é preposição', () {
      expect(
        parser.parse('liga a bomba para mim'),
        const CommandAction(GreenhouseCommand.pumpOn),
      );
    });

    test('normalize tira acentos, maiúsculas e pontuação', () {
      expect(
        VoiceCommandParser.normalize('  Ativar   VENTILAÇÃO, já! '),
        'ativar ventilacao ja',
      );
    });
  });

  group('VoicePlan', () {
    test('em AUTO, comando manual envia MANUAL antes', () {
      final plan = VoicePlan.build(
        const CommandAction(GreenhouseCommand.pumpOn),
        mode: GreenhouseMode.auto,
        isEco: false,
      );

      expect(plan.actions.map((action) => action.text), ['MANUAL', 'BOMBA ON']);
      expect(plan.switchesToManual, isTrue);
    });

    test('sem leitura assume AUTO', () {
      final plan = VoicePlan.build(
        const WindowAction(windowOpenAngle),
        mode: null,
        isEco: false,
      );

      expect(plan.actions.map((action) => action.text), [
        'MANUAL',
        'JANELA 90',
      ]);
    });

    test('em MANUAL envia só o comando', () {
      final plan = VoicePlan.build(
        const CommandAction(GreenhouseCommand.ventilationOff),
        mode: GreenhouseMode.manual,
        isEco: false,
      );

      expect(plan.actions.map((action) => action.text), ['VENT OFF']);
      expect(plan.switchesToManual, isFalse);
    });

    test('comandos aceitos em AUTO não trocam o modo', () {
      for (final command in [
        GreenhouseCommand.status,
        GreenhouseCommand.irrigate,
        GreenhouseCommand.ventMaxOn,
        GreenhouseCommand.ecoOn,
        GreenhouseCommand.manual,
      ]) {
        final plan = VoicePlan.build(
          CommandAction(command),
          mode: GreenhouseMode.auto,
          isEco: false,
        );
        expect(plan.switchesToManual, isFalse, reason: command.text);
      }
    });

    test('avisa quando o ECO vai barrar o comando', () {
      VoicePlan build(VoiceAction action) =>
          VoicePlan.build(action, mode: GreenhouseMode.manual, isEco: true);

      expect(build(const WindowAction(windowOpenAngle)).blockedByEco, isTrue);
      expect(
        build(const CommandAction(GreenhouseCommand.ventilationOn))
            .blockedByEco,
        isTrue,
      );
      expect(
        build(const CommandAction(GreenhouseCommand.ventilationOff))
            .blockedByEco,
        isFalse,
      );
    });
  });
}
