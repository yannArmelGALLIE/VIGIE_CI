import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/router/app_router.dart';
import '../features/asc/offline/report_queue.dart';
import '../features/prevention/application/zone_messages.dart';
import '../core/theme/app_theme.dart';
import 'mobile_preview_shell.dart';

class VigieApp extends ConsumerStatefulWidget {
  const VigieApp({super.key});

  @override
  ConsumerState<VigieApp> createState() => _VigieAppState();
}

class _VigieAppState extends ConsumerState<VigieApp> {
  /// Le retour de l'application au premier plan est le meilleur moment pour
  /// réessayer : c'est souvent là que le réseau est revenu.
  late final AppLifecycleListener _lifecycle = AppLifecycleListener(
    onResume: () {
      unawaited(ref.read(reportQueueProvider.notifier).flush());
      // Au retour à l'écran, on relit les messages : c'est souvent là
      // qu'on découvre ce qui a été publié entre-temps.
      ref.read(messagePollerProvider).refresh();
    },
  );

  @override
  void initState() {
    super.initState();
    _lifecycle;
    // Au démarrage : ce qui attendait depuis la dernière fois repart.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(ref.read(reportQueueProvider.notifier).flush());
      ref.read(messagePollerProvider).start();
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'VIGIE CI',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      locale: const Locale('fr'),
      supportedLocales: const [Locale('fr')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: router,
      // Toucher en dehors d'un champ referme le clavier.
      builder: (context, child) => GestureDetector(
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        behavior: HitTestBehavior.translucent,
        child: MobilePreviewShell(child: child ?? const SizedBox.shrink()),
      ),
    );
  }
}
