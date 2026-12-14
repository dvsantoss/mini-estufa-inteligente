import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AppDependencies extends StatelessWidget {
  const AppDependencies({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Services, repositories e view models entram aqui, nessa ordem
        Provider<SupabaseClient>.value(value: Supabase.instance.client),
      ],
      child: child,
    );
  }
}
