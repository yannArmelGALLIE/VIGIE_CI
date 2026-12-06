import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import 'vigie_language.dart';

/// Phrases de l'interface.
///
/// Le français est la version de référence : c'est elle qui fait foi, et
/// c'est sur elle qu'on retombe dès qu'une traduction manque.
///
/// **Règle absolue** : on n'écrit ici une phrase en dioula ou en baoulé que
/// si elle a été traduite et vérifiée par une personne qui parle la langue.
/// Une consigne de santé mal traduite est pire que pas de traduction du
/// tout. Les tables ci-dessous sont donc vides tant que ces relectures
/// n'ont pas eu lieu.
abstract final class VigieStrings {
  static const _french = <String, String>{
    'nav.home': 'Accueil',
    'nav.reports': 'Signalements',
    'nav.map': 'Carte',
    'nav.profile': 'Profil',
    'nav.prevention': 'Prévention',
    'action.report': 'Signaler',
    'action.continue': 'Continuer',
    'action.back': 'Retour',
    'action.retry': 'Réessayer',
    'action.listen': 'Écouter le message',
    'action.stop': 'Arrêter la lecture',
    'prevention.title': 'Conseils de prévention',
    'prevention.empty': 'Aucun message publié pour votre zone',
    'prevention.priority': 'Priorité',
    'language.title': 'Langue',
    'language.comingSoon': 'traduction à venir',
    'language.partial': 'traduction partielle',
    'error.network': 'Le service n\'a pas répondu. Vérifiez la connexion.',
    'error.unavailable': 'Service indisponible pour le moment.',
  };

  /// Traductions chargées depuis `assets/i18n/<code>.json` au démarrage.
  ///
  /// Hors du code exprès : un locuteur remplit le fichier, sans toucher à
  /// Dart et sans rien compiler. Une valeur vide vaut « pas encore
  /// traduit » et retombe sur le français.
  static final _loaded = <VigieLanguage, Map<String, String>>{};

  /// À appeler une fois au démarrage. Un fichier absent ou mal formé ne
  /// casse rien : la langue reste simplement annoncée comme à venir.
  static Future<void> load() async {
    for (final language in VigieLanguage.values) {
      if (language == VigieLanguage.french) continue;
      try {
        final raw = await rootBundle.loadString(
          'assets/i18n/${language.code}.json',
        );
        final decoded = jsonDecode(raw);
        if (decoded is! Map<String, dynamic>) continue;
        _loaded[language] = {
          for (final entry in decoded.entries)
            if (entry.value is String && (entry.value as String).isNotEmpty)
              entry.key: entry.value as String,
        };
      } on Object {
        _loaded[language] = const {};
      }
    }
  }

  static Map<String, String> _table(VigieLanguage language) =>
      language == VigieLanguage.french
      ? _french
      : (_loaded[language] ?? const {});

  /// Toutes les clés de l'interface, dans leur version de référence.
  static Iterable<String> get keys => _french.keys;

  /// Phrase dans la langue demandée, à défaut en français.
  static String of(String key, VigieLanguage language) {
    final translated = _table(language)[key];
    if (translated != null && translated.isNotEmpty) return translated;
    return _french[key] ?? key;
  }

  /// Part des phrases réellement traduites, de 0 à 1. Sert à dire la vérité
  /// dans le sélecteur de langue plutôt qu'à afficher un drapeau.
  static double coverage(VigieLanguage language) {
    if (language == VigieLanguage.french) return 1;
    final table = _table(language);
    if (_french.isEmpty) return 0;
    final translated = _french.keys
        .where((key) => (table[key] ?? '').isNotEmpty)
        .length;
    return translated / _french.length;
  }

  static bool isUsable(VigieLanguage language) => coverage(language) > 0;
}
