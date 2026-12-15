import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/command_repository.dart';
import '../../data/repositories/config_repository.dart';
import '../../data/repositories/reading_repository.dart';
import '../../data/repositories/speech_repository.dart';
import '../../data/services/auth_service.dart';
import '../../data/services/command_service.dart';
import '../../data/services/config_service.dart';
import '../../data/services/reading_service.dart';
import '../../data/services/speech_service.dart';
import '../../ui/auth/session_view_model.dart';

/// Dependências que vivem o app inteiro; as das telas logadas ficam em
/// `SessionDependencies`.
class AppDependencies extends StatelessWidget {
  const AppDependencies({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AuthService>(
          create: (_) => AuthService(Supabase.instance.client),
        ),
        Provider<AuthRepository>(
          create: (context) => AuthRepository(context.read<AuthService>()),
        ),
        Provider<ReadingService>(
          create: (_) => ReadingService(Supabase.instance.client),
        ),
        Provider<ReadingRepository>(
          create: (context) =>
              ReadingRepository(context.read<ReadingService>()),
        ),
        Provider<CommandService>(
          create: (_) => CommandService(Supabase.instance.client),
        ),
        Provider<CommandRepository>(
          create: (context) =>
              CommandRepository(context.read<CommandService>()),
        ),
        Provider<ConfigService>(
          create: (_) => ConfigService(Supabase.instance.client),
        ),
        Provider<ConfigRepository>(
          create: (context) => ConfigRepository(context.read<ConfigService>()),
        ),
        Provider<SpeechService>(create: (_) => SpeechService()),
        Provider<SpeechRepository>(
          create: (context) => SpeechRepository(context.read<SpeechService>()),
        ),
        ChangeNotifierProvider<SessionViewModel>(
          create: (context) =>
              SessionViewModel(context.read<AuthRepository>())..start(),
        ),
      ],
      child: child,
    );
  }
}
