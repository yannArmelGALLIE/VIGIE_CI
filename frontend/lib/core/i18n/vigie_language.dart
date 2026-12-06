/// Langues de l'interface.
///
/// Une langue n'est « disponible » que si des phrases réellement traduites
/// et vérifiées par un locuteur existent. Tant qu'il n'y en a pas, elle est
/// annoncée comme à venir : on ne laisse pas croire qu'elle est prise en
/// charge.
enum VigieLanguage {
  french('fr', 'Français'),
  dyula('dyu', 'Dioula'),
  baoule('bci', 'Baoulé');

  const VigieLanguage(this.code, this.label);

  final String code;
  final String label;

  static VigieLanguage parse(Object? code) => VigieLanguage.values
      .where((language) => language.code == code)
      .firstOrNull ??
      VigieLanguage.french;
}
