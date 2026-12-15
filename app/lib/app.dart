import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/config/app_theme.dart';
import 'core/di/session_dependencies.dart';
import 'data/repositories/auth_repository.dart';
import 'ui/auth/login_view.dart';
import 'ui/auth/login_view_model.dart';
import 'ui/auth/new_password_view.dart';
import 'ui/auth/new_password_view_model.dart';
import 'ui/auth/session_view_model.dart';
import 'ui/shell/app_shell.dart';

/// Escolhe entre login, senha nova e o app conforme a sessão.
class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    final (userId, isRecoveringPassword) = context
        .select<SessionViewModel, (String?, bool)>(
          (session) => (session.user?.id, session.isRecoveringPassword),
        );

    // Os providers ficam acima do MaterialApp para valer também nas rotas
    // empilhadas (ex.: comando por voz); a chave recria tudo a cada sessão
    if (userId == null) {
      return ChangeNotifierProvider(
        create: (context) => LoginViewModel(context.read<AuthRepository>()),
        child: const _Material(home: LoginView()),
      );
    }

    // Voltou pelo link de "esqueci a senha": cria a senha antes de entrar
    if (isRecoveringPassword) {
      return ChangeNotifierProvider(
        create: (context) =>
            NewPasswordViewModel(context.read<AuthRepository>()),
        child: const _Material(home: NewPasswordView()),
      );
    }

    return SessionDependencies(
      key: ValueKey(userId),
      child: const _Material(home: AppShell()),
    );
  }
}

class _Material extends StatelessWidget {
  const _Material({required this.home});

  final Widget home;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Miniestufa Inteligente',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: home,
    );
  }
}
