import 'package:flutter_svg/flutter_svg.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'stroke_icon.dart';

import 'tokens.dart';

/// Illustrations de la maquette : les dessins fixes sont des fichiers
/// `assets/svg/`, les dessins paramétrés (avatars, pastille de date) sont
/// reconstruits avec les mêmes tracés et les mêmes couleurs.
abstract final class VigieFigure {
  static Widget asset(String name, {double? width, double? height}) =>
      SvgPicture.asset(
        'assets/svg/$name.svg',
        width: width,
        height: height,
        fit: BoxFit.contain,
      );

  /// Illustration ronde fournie par l'équipe.
  static Widget disc(String path, double size) => ClipOval(
    child: Image.asset(path, width: size, height: size, fit: BoxFit.cover),
  );

  /// Avatar de tranche d'âge (planche 3, question 4).
  static Widget ageAvatar(AgeBucket bucket, {double size = 46}) {
    final image = bucket.image;
    if (image != null) return disc(image, size);

    final extra = bucket.extra.isEmpty
        ? ''
        : '<path d="${bucket.extra}" stroke="${bucket.extraColor}" '
              'stroke-width="1.6" fill="none" stroke-linecap="round"/>';
    return SvgPicture.string(
      '<svg xmlns="http://www.w3.org/2000/svg" width="$size" height="$size" '
      'viewBox="0 0 58 58" fill="none">'
      '<path d="${bucket.body}" fill="${bucket.shirt}"/>'
      '<circle cx="29" cy="${bucket.headY}" r="${bucket.headR}" fill="#8B5A3C"/>'
      '<path d="${bucket.hair}" fill="${bucket.hairColor}"/>'
      '<circle cx="${bucket.eyeL}" cy="${bucket.eyeY}" r="1.6" fill="#2A1A12"/>'
      '<circle cx="${bucket.eyeR}" cy="${bucket.eyeY}" r="1.6" fill="#2A1A12"/>'
      '<path d="${bucket.smile}" stroke="#2A1A12" stroke-width="1.6" '
      'stroke-linecap="round"/>'
      '$extra'
      '</svg>',
      width: size,
      height: size,
    );
  }

  /// Avatar de sexe (planche 3, question 5).
  static Widget sexAvatar(SexOption option, {double size = 40}) {
    final image = option.image;
    if (image != null) return disc(image, size);

    return SvgPicture.string(
      '<svg xmlns="http://www.w3.org/2000/svg" width="$size" height="$size" '
      'viewBox="0 0 40 40" fill="none">'
      '<circle cx="20" cy="20" r="19" fill="${option.tintHex}"/>'
      '<path d="${option.body}" fill="${option.colorHex}"/>'
      '<circle cx="20" cy="15" r="6.5" fill="#8B5A3C"/>'
      '<path d="${option.hair}" fill="${option.hairColor}"/>'
      '</svg>',
      width: size,
      height: size,
    );
  }

  /// Pastille calendrier des choix « Aujourd'hui / Hier / Autre jour ».
  /// Icône de la bibliothèque Lucide, lisible à petite taille.
  static Widget dateChipIcon({required bool selected, double size = 30}) =>
      Icon(
        LucideIcons.calendarDays,
        size: size * 0.8,
        color: selected ? VigieColors.blue : VigieColors.slateAlt,
      );
}

/// Paramètres d'un avatar de tranche d'âge, repris de la planche 3.
class AgeBucket {
  const AgeBucket({
    this.image,
    required this.id,
    required this.label,
    required this.range,
    required this.apiValue,
    required this.bubble,
    required this.headY,
    required this.headR,
    required this.body,
    required this.shirt,
    required this.hair,
    required this.hairColor,
    required this.eyeL,
    required this.eyeR,
    required this.eyeY,
    required this.smile,
    this.extra = '',
    this.extraColor = '#000000',
  });

  /// Illustration ronde fournie par l'équipe ; à défaut, l'avatar dessiné.
  final String? image;
  final String id;
  final String label;
  final String range;

  /// Valeur envoyée au serveur, parmi l'énumération du contrat.
  final String apiValue;
  final Color bubble;
  final double headY;
  final double headR;
  final String body;
  final String shirt;
  final String hair;
  final String hairColor;
  final double eyeL;
  final double eyeR;
  final double eyeY;
  final String smile;
  final String extra;
  final String extraColor;

  static const all = <AgeBucket>[
    AgeBucket(
      image: 'assets/images/age_bebe.jpg',
      id: 'a1',
      label: 'Bébé',
      range: '0 – 4 ans',
      apiValue: '0-4',
      bubble: Color(0xFFFFE9F0),
      headY: 26,
      headR: 13,
      body: 'M15 58 C15 44 21 39 29 39 C37 39 43 44 43 58Z',
      shirt: '#F7A8C0',
      hair: 'M17 22 C18 13 40 13 41 22 C36 18 22 18 17 22Z',
      hairColor: '#FFFFFF',
      eyeL: 24,
      eyeR: 34,
      eyeY: 27,
      smile: 'M25 32 q4 3 8 0',
      extra: 'M29 13 q2 -4 5 -3',
      extraColor: '#2A1A12',
    ),
    AgeBucket(
      image: 'assets/images/age_enfant.jpg',
      id: 'a2',
      label: 'Enfant',
      range: '5 – 14 ans',
      apiValue: '5-14',
      bubble: Color(0xFFE2EEFF),
      headY: 23,
      headR: 12,
      body: 'M13 58 C13 42 20 36 29 36 C38 36 45 42 45 58Z',
      shirt: '#6FA8F5',
      hair:
          'M17 21 C17 9 41 9 41 21 C38 15 20 15 17 21Z '
          'M14 22 a4 4 0 1 0 6 -4Z M44 22 a4 4 0 1 1 -6 -4Z',
      hairColor: '#1E1B18',
      eyeL: 25,
      eyeR: 33,
      eyeY: 24,
      smile: 'M25 28 q4 3 8 0',
    ),
    AgeBucket(
      image: 'assets/images/age_adulte.jpg',
      id: 'a3',
      label: 'Jeune',
      range: '15 – 24 ans',
      apiValue: '15-24',
      bubble: Color(0xFFE3F6E9),
      headY: 21,
      headR: 11,
      body: 'M11 58 C11 40 19 33 29 33 C39 33 47 40 47 58Z',
      shirt: '#3FBF5C',
      hair: 'M17 19 C16 6 42 6 41 19 C40 12 18 12 17 19Z',
      hairColor: '#1E1B18',
      eyeL: 25,
      eyeR: 33,
      eyeY: 22,
      smile: 'M25 26 q4 3 8 0',
    ),
    AgeBucket(
      image: 'assets/images/age_adulte.jpg',
      id: 'a4',
      label: 'Adulte',
      range: '25 – 44 ans',
      apiValue: '25-44',
      bubble: Color(0xFFE3F6E9),
      headY: 21,
      headR: 11,
      body: 'M11 58 C11 40 19 33 29 33 C39 33 47 40 47 58Z',
      shirt: '#3FBF5C',
      hair: 'M17 19 C16 6 42 6 41 19 C40 12 18 12 17 19Z',
      hairColor: '#1E1B18',
      eyeL: 25,
      eyeR: 33,
      eyeY: 22,
      smile: 'M25 26 q4 3 8 0',
    ),
    AgeBucket(
      image: 'assets/images/age_aine.jpg',
      id: 'a5',
      label: 'Adulte mûr',
      range: '45 – 64 ans',
      apiValue: '45-64',
      bubble: Color(0xFFF1ECFF),
      headY: 21,
      headR: 11,
      body: 'M11 58 C11 40 19 33 29 33 C39 33 47 40 47 58Z',
      shirt: '#9C88F0',
      hair: 'M17 19 C16 7 42 7 41 19 C39 13 19 13 17 19Z',
      hairColor: '#6B6F7A',
      eyeL: 25,
      eyeR: 33,
      eyeY: 22,
      smile: 'M25 27 q4 2 8 0',
    ),
    AgeBucket(
      image: 'assets/images/age_aine.jpg',
      id: 'a6',
      label: 'Aîné',
      range: '65 ans et +',
      apiValue: '65+',
      bubble: Color(0xFFF1ECFF),
      headY: 21,
      headR: 11,
      body: 'M11 58 C11 40 19 33 29 33 C39 33 47 40 47 58Z',
      shirt: '#9C88F0',
      hair: 'M17 19 C16 7 42 7 41 19 C39 13 19 13 17 19Z',
      hairColor: '#D9DDE3',
      eyeL: 25,
      eyeR: 33,
      eyeY: 22,
      smile: 'M25 27 q4 2 8 0',
      extra:
          'M21 22 a3.5 3.5 0 1 0 7 0 a3.5 3.5 0 1 0 -7 0 '
          'M30 22 a3.5 3.5 0 1 0 7 0 a3.5 3.5 0 1 0 -7 0 M28 22 h2',
      extraColor: '#5B6475',
    ),
  ];
}

/// Paramètres d'un avatar de sexe, repris de la planche 3.
class SexOption {
  const SexOption({
    this.image,
    required this.id,
    required this.label,
    required this.apiValue,
    required this.tint,
    required this.color,
    required this.body,
    required this.hair,
    required this.hairColor,
  });

  /// Illustration ronde fournie par l'équipe ; à défaut, l'avatar dessiné.
  final String? image;
  final String id;
  final String label;

  /// Valeur envoyée au serveur, parmi l'énumération du contrat.
  final String apiValue;
  final Color tint;
  final Color color;
  final String body;
  final String hair;
  final String hairColor;

  String get tintHex => _hex(tint);
  String get colorHex => _hex(color);

  static String _hex(Color color) {
    final value = color.toARGB32() & 0xFFFFFF;
    return '#${value.toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }

  static const all = <SexOption>[
    SexOption(
      image: 'assets/images/sexe_femme.jpg',
      id: 'F',
      label: 'Une femme',
      apiValue: 'female',
      tint: Color(0xFFFFE4EC),
      color: Color(0xFFF27BA5),
      body: 'M8 36 C9 26 14 23 20 23 C26 23 31 26 32 36Z',
      hair:
          'M13 14 C12 6 28 6 27 14 C30 10 26 4 20 4 C14 4 10 9 13 14Z '
          'M24 7 c4 -3 8 0 6 4Z',
      hairColor: '#F39200',
    ),
    SexOption(
      image: 'assets/images/sexe_homme.jpg',
      id: 'H',
      label: 'Un homme',
      apiValue: 'male',
      tint: Color(0xFFE2EEFF),
      color: Color(0xFF4E8FE8),
      body: 'M8 36 C9 26 14 23 20 23 C26 23 31 26 32 36Z',
      hair: 'M13.5 13 C13 7 27 7 26.5 13 C25 10 15 10 13.5 13Z',
      hairColor: '#1E1B18',
    ),
  ];
}

/// Apparence d'une tuile de syndrome (planche 3, question 1), rattachée au
/// code de syndrome du référentiel.
class SyndromeFigure {
  const SyndromeFigure({
    required this.codes,
    required this.asset,
    required this.bubble,
    this.image,
    this.icon,
  });

  final List<String> codes;
  final String asset;
  final Color bubble;

  /// Illustration ronde fournie par l'équipe ; à défaut, le dessin vectoriel
  /// dans sa bulle de couleur.
  final String? image;

  /// Tracé au trait, pour un syndrome du référentiel qui n'a pas de dessin
  /// (« autre signe », par exemple).
  final String? icon;

  static const _figures = <SyndromeFigure>[
    SyndromeFigure(
      codes: ['fever_rash'],
      image: 'assets/images/syndrome_fever_rash.jpg',
      asset: 'syndrome_rash',
      bubble: Color(0xFFFFE6E3),
    ),
    SyndromeFigure(
      codes: ['fever_cough'],
      image: 'assets/images/syndrome_fever_cough.jpg',
      asset: 'syndrome_cough',
      bubble: Color(0xFFE2EEFF),
    ),
    SyndromeFigure(
      codes: ['acute_diarrhea'],
      image: 'assets/images/syndrome_acute_diarrhea.jpg',
      asset: 'syndrome_diarrhea',
      bubble: Color(0xFFFFEBDD),
    ),
    SyndromeFigure(
      codes: ['fever_only'],
      image: 'assets/images/syndrome_fever_only.jpg',
      asset: 'syndrome_fever',
      bubble: Color(0xFFFFF1D6),
    ),
  ];

  /// Tuile neutre : utilisée pour tout syndrome du référentiel qui n'a pas
  /// d'illustration, afin de ne jamais prêter le dessin d'une maladie à une
  /// autre.
  static const other = SyndromeFigure(
    codes: ['other'],
    asset: '',
    bubble: Color(0xFFE9EEF5),
    icon: VigiePaths.plus,
  );

  /// Retrouve le dessin par code de syndrome ; à défaut, la tuile neutre.
  static SyndromeFigure forCode(String code, int index) {
    for (final figure in _figures) {
      if (figure.codes.contains(code)) return figure;
    }
    return other;
  }
}

/// Apparence d'une question de gravité (planche 4).
class SeverityFigure {
  const SeverityFigure({
    this.image,
    required this.tag,
    required this.asset,
    required this.bubble,
    required this.tagColor,
  });

  /// Illustration ronde fournie par l'équipe ; à défaut, le dessin.
  final String? image;
  final String tag;
  final String asset;
  final Color bubble;
  final Color tagColor;

  static const _figures = <SeverityFigure>[
    SeverityFigure(
      image: 'assets/images/gravite_respiration.jpg',
      tag: 'Respiration',
      asset: 'q_lungs',
      bubble: Color(0xFFE4EDFF),
      tagColor: VigieColors.blueDeep,
    ),
    SeverityFigure(
      image: 'assets/images/gravite_faiblesse.jpg',
      tag: 'Faiblesse',
      asset: 'q_weak',
      bubble: Color(0xFFF1E8FF),
      tagColor: VigieColors.purpleDeep,
    ),
    SeverityFigure(
      image: 'assets/images/gravite_convulsions.jpg',
      tag: 'Convulsions',
      asset: 'q_brain',
      bubble: Color(0xFFFFE6EE),
      tagColor: VigieColors.pink,
    ),
    SeverityFigure(
      tag: 'Boire',
      asset: 'q_drink',
      bubble: Color(0xFFDCF5F2),
      tagColor: VigieColors.teal,
    ),
  ];

  static SeverityFigure at(int index) => _figures[index % _figures.length];
}
