import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../offline/local_store.dart';
import 'vigie_language.dart';

const _fileName = 'language';

/// Langue choisie de chaque côté.
///
/// Les deux espaces sont indépendants : un agent peut travailler en
/// français pendant qu'un citoyen lit la même application dans sa langue.
class LanguagePreferences {
  const LanguagePreferences({
    this.citizen = VigieLanguage.french,
    this.asc = VigieLanguage.french,
  });

  final VigieLanguage citizen;
  final VigieLanguage asc;

  LanguagePreferences copyWith({VigieLanguage? citizen, VigieLanguage? asc}) =>
      LanguagePreferences(
        citizen: citizen ?? this.citizen,
        asc: asc ?? this.asc,
      );

  Map<String, dynamic> toJson() => {'citizen': citizen.code, 'asc': asc.code};

  factory LanguagePreferences.fromJson(Map<String, dynamic> json) =>
      LanguagePreferences(
        citizen: VigieLanguage.parse(json['citizen']),
        asc: VigieLanguage.parse(json['asc']),
      );
}

/// Le choix survit à la fermeture de l'application : on ne redemande pas sa
/// langue à quelqu'un à chaque ouverture.
class LanguageSettings extends Notifier<LanguagePreferences> {
  @override
  LanguagePreferences build() {
    Future.microtask(_restore);
    return const LanguagePreferences();
  }

  Future<void> _restore() async {
    final stored = await ref.read(localStoreProvider).readObject(_fileName);
    if (stored == null) return;
    state = LanguagePreferences.fromJson(stored);
  }

  Future<void> _save() =>
      ref.read(localStoreProvider).writeObject(_fileName, state.toJson());

  void selectCitizen(VigieLanguage language) {
    state = state.copyWith(citizen: language);
    _save();
  }

  void selectAsc(VigieLanguage language) {
    state = state.copyWith(asc: language);
    _save();
  }
}

final languageSettingsProvider =
    NotifierProvider<LanguageSettings, LanguagePreferences>(
      LanguageSettings.new,
    );

/// Langue de l'espace citoyen.
final citizenLanguageProvider = Provider<VigieLanguage>(
  (ref) => ref.watch(languageSettingsProvider).citizen,
);

/// Langue de l'espace agent, distincte de celle du citoyen.
final ascLanguageProvider = Provider<VigieLanguage>(
  (ref) => ref.watch(languageSettingsProvider).asc,
);
