import '../data/asc_models.dart';

/// Période observée par la carte « Activité de la zone ».
enum ActivityPeriod {
  week(7, '7 jours'),
  month(30, '30 jours');

  const ActivityPeriod(this.days, this.label);

  final int days;
  final String label;
}

/// Les trois colonnes de la carte d'activité.
///
/// Le contrat d'API ne décrit pas encore d'état de traitement : `transmis`
/// est donc le total réellement envoyé, et les deux autres ne sont calculés
/// que si le serveur renvoie un champ `status`.
enum ActivityBucket { sent, pending, treated }

/// Activité de l'agent sur une période, calculée à partir de ses
/// signalements. Aucun chiffre n'est écrit en dur.
class ActivityData {
  const ActivityData({
    required this.totals,
    required this.bars,
    required this.labels,
    required this.dates,
    required this.previousTotal,
    required this.statusAvailable,
  });

  /// Nombre de signalements par colonne sur la période.
  final Map<ActivityBucket, int> totals;

  /// Valeurs du graphique, par colonne.
  final Map<ActivityBucket, List<int>> bars;

  /// Étiquettes des barres : L M M J V S D, ou S1…S5.
  final List<String> labels;

  /// Date couverte par chaque barre, pour l'infobulle.
  final List<DateTime> dates;

  /// Total transmis sur la période précédente de même durée.
  final int previousTotal;

  /// Faux quand aucun signalement ne porte d'état : les colonnes « en
  /// attente » et « traités » ne sont alors pas affichées comme des chiffres.
  final bool statusAvailable;

  int total(ActivityBucket bucket) => totals[bucket] ?? 0;

  List<int> series(ActivityBucket bucket) =>
      bars[bucket] ?? List<int>.filled(labels.length, 0);

  /// Écart avec la période précédente, sur les signalements transmis.
  int get delta => total(ActivityBucket.sent) - previousTotal;

  static const _weekdays = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];

  /// Construit l'activité à partir des signalements de l'agent.
  ///
  /// `now` est injecté pour que le calcul soit vérifiable.
  factory ActivityData.from(
    List<AscReport> reports,
    ActivityPeriod period,
    DateTime now,
  ) {
    final today = DateTime(now.year, now.month, now.day);
    final start = today.subtract(Duration(days: period.days - 1));
    final previousStart = start.subtract(Duration(days: period.days));
    final bars = period == ActivityPeriod.week ? 7 : 5;

    final series = {
      for (final bucket in ActivityBucket.values)
        bucket: List<int>.filled(bars, 0),
    };
    final totals = {for (final bucket in ActivityBucket.values) bucket: 0};
    var previous = 0;
    var statusAvailable = false;

    for (final report in reports) {
      final created = report.createdAt.toLocal();
      final day = DateTime(created.year, created.month, created.day);

      if (!day.isBefore(previousStart) && day.isBefore(start)) previous++;
      if (day.isBefore(start) || day.isAfter(today)) continue;

      final index = period == ActivityPeriod.week
          ? day.difference(start).inDays
          : (day.difference(start).inDays ~/ 7).clamp(0, bars - 1);

      void count(ActivityBucket bucket) {
        series[bucket]![index]++;
        totals[bucket] = totals[bucket]! + 1;
      }

      count(ActivityBucket.sent);
      final status = report.status;
      if (status != null) {
        statusAvailable = true;
        count(
          status == 'traité' ? ActivityBucket.treated : ActivityBucket.pending,
        );
      }
    }

    final labels = <String>[];
    final dates = <DateTime>[];
    for (var i = 0; i < bars; i++) {
      if (period == ActivityPeriod.week) {
        final day = start.add(Duration(days: i));
        labels.add(_weekdays[day.weekday - 1]);
        dates.add(day);
      } else {
        labels.add('S${i + 1}');
        dates.add(start.add(Duration(days: i * 7)));
      }
    }

    return ActivityData(
      totals: totals,
      bars: series,
      labels: labels,
      dates: dates,
      previousTotal: previous,
      statusAvailable: statusAvailable,
    );
  }
}
