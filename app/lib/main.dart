import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart' show GoogleFonts;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/di/app_dependencies.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Fontes vêm de assets/fonts/google; sem download, funciona offline
  GoogleFonts.config.allowRuntimeFetching = false;

  // Valores vêm do env.json via --dart-define-from-file
  await Supabase.initialize(
    url: const String.fromEnvironment('SUPABASE_URL'),
    publishableKey: const String.fromEnvironment('SUPABASE_KEY'),
  );

  runApp(const AppDependencies(child: App()));
}
