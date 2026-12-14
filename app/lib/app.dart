import 'package:flutter/material.dart';

import 'core/config/app_theme.dart';
import 'ui/readings/readings_view.dart';

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Miniestufa Inteligente',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const ReadingsView(),
    );
  }
}
