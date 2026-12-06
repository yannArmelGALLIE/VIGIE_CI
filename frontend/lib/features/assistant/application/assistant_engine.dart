import '../../prevention/data/prevention_models.dart';

/// Recherche dans les documents validés.
///
/// L'assistant ne rédige rien. Il retrouve, parmi les messages de prévention
/// **publiés par le service**, ceux qui répondent à la question, et les cite
/// mot pour mot avec leur source. S'il ne trouve pas, il le dit : aucune
/// réponse n'est fabriquée.
abstract final class AssistantEngine {
  /// Mots trop courants pour distinguer un sujet d'un autre.
  static const _stopWords = {
    'a', 'ai', 'au', 'aux', 'avec', 'ce', 'ces', 'dans', 'de', 'des', 'du',
    'elle', 'en', 'est', 'et', 'eu', 'il', 'je', 'la', 'le', 'les', 'leur',
    'lui', 'ma', 'mais', 'me', 'mes', 'mon', 'ne', 'nos', 'notre', 'nous',
    'on', 'ou', 'par', 'pas', 'pour', 'qu', 'que', 'qui', 'quoi', 'sa', 'se',
    'ses', 'son', 'sur', 'ta', 'te', 'tes', 'toi', 'ton', 'tu', 'un', 'une',
    'vos', 'votre', 'vous', 'y', 'comment', 'quand', 'faire', 'faut',
    'est-ce', 'quel', 'quelle', 'dois', 'doit',
  };

  /// Minuscules, sans accents ni ponctuation : « Fièvre » et « fievre »
  /// doivent se rencontrer.
  static String normalize(String input) {
    const accents = {
      'à': 'a', 'â': 'a', 'ä': 'a', 'á': 'a', 'ã': 'a',
      'ç': 'c',
      'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e',
      'î': 'i', 'ï': 'i', 'í': 'i',
      'ô': 'o', 'ö': 'o', 'ó': 'o', 'õ': 'o',
      'ù': 'u', 'û': 'u', 'ü': 'u', 'ú': 'u',
      'ÿ': 'y', 'ñ': 'n',
    };
    final buffer = StringBuffer();
    for (final rune in input.toLowerCase().runes) {
      final character = String.fromCharCode(rune);
      final plain = accents[character] ?? character;
      buffer.write(RegExp(r'[a-z0-9]').hasMatch(plain) ? plain : ' ');
    }
    return buffer.toString();
  }

  /// Mots porteurs de sens d'une question.
  static Set<String> keywords(String question) => normalize(question)
      .split(' ')
      .where((word) => word.length > 2 && !_stopWords.contains(word))
      .toSet();

  /// Messages validés qui répondent à la question, du plus pertinent au
  /// moins pertinent. Liste vide si rien ne correspond — et c'est une
  /// réponse en soi.
  static List<PreventionMessage> search(
    String question,
    List<PreventionMessage> corpus, {
    int limit = 3,
  }) {
    final words = keywords(question);
    if (words.isEmpty) return const [];

    final scored = <(PreventionMessage, int)>[];
    for (final message in corpus) {
      final title = normalize(message.title);
      final content = normalize(message.content);
      var score = 0;
      for (final word in words) {
        // Un mot du titre compte double : c'est le sujet du message.
        if (title.contains(word)) score += 2;
        if (content.contains(word)) score += 1;
      }
      // Un message prioritaire remonte, à pertinence égale.
      if (score > 0 && message.isPriority) score += 1;
      if (score > 0) scored.add((message, score));
    }

    scored.sort((left, right) => right.$2.compareTo(left.$2));
    return scored.take(limit).map((entry) => entry.$1).toList(growable: false);
  }

  /// Sujets réellement publiés, proposés comme points de départ.
  ///
  /// Ce sont les titres des messages du service, pas des questions
  /// inventées : l'utilisateur voit ce dont l'assistant peut parler.
  static List<String> suggestions(
    List<PreventionMessage> corpus, {
    int limit = 4,
  }) {
    final ordered = [...corpus]
      ..sort((left, right) {
        if (left.isPriority != right.isPriority) return left.isPriority ? -1 : 1;
        return right.publishedAt.compareTo(left.publishedAt);
      });
    return ordered.take(limit).map((item) => item.title).toList(growable: false);
  }
}
