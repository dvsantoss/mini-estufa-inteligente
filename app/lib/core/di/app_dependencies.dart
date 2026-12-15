import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/repositories/command_repository.dart';
import '../../data/repositories/config_repository.dart';
import '../../data/repositories/reading_repository.dart';
import '../../data/services/command_service.dart';
import '../../data/services/config_service.dart';
import '../../data/services/reading_service.dart';
import '../../data/services/speech_service.dart';
import '../../ui/controls/controls_view_model.dart';
import '../../ui/greenhouse/dashboard_view_model.dart';
import '../../ui/history/history_view_model.dart';
import '../../ui/settings/config_view_model.dart';

class AppDependencies extends StatelessWidget {
  const AppDependencies({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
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
          create: (context) =>
              ConfigRepository(context.read<ConfigService>()),
        ),
        Provider<SpeechService>(create: (_) => SpeechService()),
        ChangeNotifierProvider<DashboardViewModel>(
          create: (context) =>
              DashboardViewModel(context.read<ReadingRepository>())..start(),
        ),
        ChangeNotifierProvider<ControlsViewModel>(
          create: (context) =>
              ControlsViewModel(context.read<CommandRepository>())..start(),
        ),
        // Carrega ao abrir a aba Histórico (AppShell), não na abertura do app
        ChangeNotifierProvider<HistoryViewModel>(
          create: (context) =>
              HistoryViewModel(context.read<ReadingRepository>()),
        ),
        ChangeNotifierProvider<ConfigViewModel>(
          create: (context) => ConfigViewModel(context.read<ConfigRepository>())
            ..load(),
        ),
      ],
      child: child,
    );
  }
}
