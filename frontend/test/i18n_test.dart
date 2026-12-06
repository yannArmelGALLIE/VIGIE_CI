import 'package:flutter_test/flutter_test.dart';
import 'package:vigie_ci_frontend/core/i18n/translations.dart';
import 'package:vigie_ci_frontend/core/i18n/vigie_language.dart';

void main() {
  test('le français est la version de référence', () {
    expect(VigieStrings.of('nav.home', VigieLanguage.french), 'Accueil');
    expect(VigieStrings.coverage(VigieLanguage.french), 1);
  });

  test('une langue sans traduction retombe sur le français', () {
    // Tant que `assets/i18n/dyu.json` n'est pas rempli, rien n'est chargé.
    expect(VigieStrings.of('nav.home', VigieLanguage.dyula), 'Accueil');
    expect(VigieStrings.of('action.report', VigieLanguage.baoule), 'Signaler');
  });

  test('une langue vide est annoncée comme indisponible', () {
    expect(VigieStrings.coverage(VigieLanguage.dyula), 0);
    expect(VigieStrings.isUsable(VigieLanguage.dyula), isFalse);
    expect(VigieStrings.isUsable(VigieLanguage.baoule), isFalse);
  });

  test('une clé inconnue ne fait pas tomber l\'application', () {
    expect(VigieStrings.of('clef.inexistante', VigieLanguage.french),
        'clef.inexistante');
  });

  test('le fichier à remplir couvre exactement les clés de référence', () {
    expect(VigieStrings.keys.toSet().length, VigieStrings.keys.length);
    expect(VigieStrings.keys, contains('prevention.title'));
    expect(VigieStrings.keys.length, greaterThanOrEqualTo(15));
  });

  test('la langue se lit depuis son code, avec repli', () {
    expect(VigieLanguage.parse('dyu'), VigieLanguage.dyula);
    expect(VigieLanguage.parse('bci'), VigieLanguage.baoule);
    expect(VigieLanguage.parse('inconnu'), VigieLanguage.french);
    expect(VigieLanguage.parse(null), VigieLanguage.french);
  });
}
