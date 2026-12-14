import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/repositories/reading_repository.dart';
import '../../data/services/reading_service.dart';
import '../../ui/readings/readings_view_model.dart';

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
        ChangeNotifierProvider<ReadingsViewModel>(
          create: (context) =>
              ReadingsViewModel(context.read<ReadingRepository>())..start(),
        ),
      ],
      child: child,
    );
  }
}
