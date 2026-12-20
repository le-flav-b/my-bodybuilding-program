import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_bodybuilding_program/app/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Portrait only: every screen, dialog and sheet stays vertical (the
  // activity is also locked in AndroidManifest.xml).
  await SystemChrome.setPreferredOrientations(App.orientations);
  runApp(const ProviderScope(child: App()));
}
