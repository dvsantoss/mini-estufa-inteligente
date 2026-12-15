import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../data/repositories/command_repository.dart';
import '../../data/repositories/reading_repository.dart';
import '../../data/repositories/speech_repository.dart';
import '../../ui/voice/voice_command_view_model.dart';

/// View model da tela de voz: nasce ao abrir a tela, já ouvindo, e é
/// descartado ao fechar.
class VoiceDependencies extends StatelessWidget {
  const VoiceDependencies({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => VoiceCommandViewModel(
        context.read<SpeechRepository>(),
        context.read<CommandRepository>(),
        context.read<ReadingRepository>(),
      )..listen(),
      child: child,
    );
  }
}
