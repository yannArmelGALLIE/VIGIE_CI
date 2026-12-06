import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'app/vigie_app.dart';
import 'core/config/app_environment.dart';
import 'core/i18n/translations.dart';
import 'core/demo/demo_repositories.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LucideIcons.forceCompileTimeTreeShaking();
  // Les traductions vivent dans des fichiers d'assets : on les lit avant
  // d'afficher quoi que ce soit, pour ne jamais montrer une langue à moitié
  // chargée.
  await VigieStrings.load();
  runApp(const VigieRoot());
}

/// Racine de l'application : elle recrée la portée Riverpod quand on change
/// d'environnement, pour qu'aucune donnée de démonstration ne survive à un
/// passage sur le service réel, ni l'inverse.
class VigieRoot extends StatelessWidget {
  const VigieRoot({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<AppEnvironment>(
    valueListenable: appEnvironment,
    builder: (context, environment, _) => ProviderScope(
      key: ValueKey(environment),
      overrides: environment.demo ? demoOverrides : const [],
      child: const VigieApp(),
    ),
  );
}
