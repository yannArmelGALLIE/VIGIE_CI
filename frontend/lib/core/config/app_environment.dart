import 'package:material_ui/material_ui.dart' show ValueNotifier;

import 'api_config.dart';

/// Mode simulation : les écrans sont alimentés par des données de
/// démonstration au lieu des services Auth et Surveillance.
///
/// Valeur de départ seulement : elle peut être changée pendant la
/// démonstration depuis les réglages, sans recompiler.
///
///     flutter run --dart-define=VIGIE_DEMO=false
const kDemoMode = bool.fromEnvironment('VIGIE_DEMO', defaultValue: true);

/// Ce à quoi l'application est branchée : la simulation, ou deux services.
class AppEnvironment {
  const AppEnvironment({
    required this.demo,
    required this.authBaseUrl,
    required this.surveillanceBaseUrl,
  });

  /// Valeurs de départ, fournies au lancement par `--dart-define`.
  factory AppEnvironment.initial() => const AppEnvironment(
    demo: kDemoMode,
    authBaseUrl: ApiConfig.authBaseUrl,
    surveillanceBaseUrl: ApiConfig.surveillanceBaseUrl,
  );

  final bool demo;
  final String authBaseUrl;
  final String surveillanceBaseUrl;

  AppEnvironment copyWith({
    bool? demo,
    String? authBaseUrl,
    String? surveillanceBaseUrl,
  }) => AppEnvironment(
    demo: demo ?? this.demo,
    authBaseUrl: authBaseUrl ?? this.authBaseUrl,
    surveillanceBaseUrl: surveillanceBaseUrl ?? this.surveillanceBaseUrl,
  );

  @override
  bool operator ==(Object other) =>
      other is AppEnvironment &&
      other.demo == demo &&
      other.authBaseUrl == authBaseUrl &&
      other.surveillanceBaseUrl == surveillanceBaseUrl;

  @override
  int get hashCode => Object.hash(demo, authBaseUrl, surveillanceBaseUrl);
}

/// Environnement courant.
///
/// Il vit hors de Riverpod parce qu'en changer recrée tout l'arbre de
/// dépendances : passer de la simulation au service réel remet
/// l'application à zéro, ce qui est exactement le comportement voulu — on ne
/// mélange pas une session de démonstration et une session réelle.
final appEnvironment = ValueNotifier<AppEnvironment>(AppEnvironment.initial());
