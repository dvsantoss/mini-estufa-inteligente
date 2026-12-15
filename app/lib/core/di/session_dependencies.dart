import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../data/repositories/command_repository.dart';
import '../../data/repositories/config_repository.dart';
import '../../data/repositories/reading_repository.dart';
import '../../ui/controls/controls_view_model.dart';
import '../../ui/greenhouse/dashboard_view_model.dart';
import '../../ui/history/history_view_model.dart';
import '../../ui/settings/config_view_model.dart';

/// View models das telas logadas: nascem depois do login (as consultas já
/// saem com o token do usuário) e são descartados no logout.
class SessionDependencies extends StatelessWidget {
  const SessionDependencies({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<DashboardViewModel>(
          create: (context) => DashboardViewModel(
            context.read<ReadingRepository>(),
            context.read<ConfigRepository>(),
          )..start(),
        ),
        ChangeNotifierProvider<ControlsViewModel>(
          create: (context) => ControlsViewModel(
            context.read<CommandRepository>(),
            context.read<ReadingRepository>(),
          )..start(),
        ),
        // Carrega ao abrir a aba Histórico (AppShell), não na abertura do app
        ChangeNotifierProvider<HistoryViewModel>(
          create: (context) => HistoryViewModel(
            context.read<ReadingRepository>(),
            context.read<ConfigRepository>(),
          )..start(),
        ),
        ChangeNotifierProvider<ConfigViewModel>(
          create: (context) => ConfigViewModel(
            context.read<ConfigRepository>(),
            context.read<CommandRepository>(),
            context.read<ReadingRepository>(),
          )..start(),
        ),
      ],
      child: child,
    );
  }
}
