import 'package:flutter_test/flutter_test.dart';
import 'package:vigie_ci_frontend/features/asc/application/asc_activity.dart';
import 'package:vigie_ci_frontend/features/asc/data/asc_models.dart';

AscReport _report(DateTime createdAt, {String? status}) => AscReport(
  id: 'report-${createdAt.microsecondsSinceEpoch}',
  syndromeId: 'syndrome-fever-only',
  localityId: 'locality-bouake',
  onsetDate: '2026-12-01',
  createdAt: createdAt,
  vigilanceLevel: 'low',
  status: status,
);

void main() {
  // Jeudi 5 décembre 2026, la date du jury.
  final now = DateTime(2026, 12, 5, 16, 30);

  test('la semaine est découpée en sept barres, la dernière étant le jour', () {
    final data = ActivityData.from([
      _report(DateTime(2026, 12, 5, 9)),
      _report(DateTime(2026, 12, 5, 11)),
      _report(DateTime(2026, 12, 3, 8)),
    ], ActivityPeriod.week, now);

    expect(data.labels.length, 7);
    expect(data.labels.last, 'S'); // 5 décembre 2026 est un samedi.
    expect(data.series(ActivityBucket.sent).last, 2);
    expect(data.series(ActivityBucket.sent)[4], 1);
    expect(data.total(ActivityBucket.sent), 3);
  });

  test('les signalements hors période ne sont pas comptés', () {
    final data = ActivityData.from([
      _report(DateTime(2026, 12, 4)),
      _report(DateTime(2026, 11, 20)),
      _report(DateTime(2026, 12, 20)),
    ], ActivityPeriod.week, now);

    expect(data.total(ActivityBucket.sent), 1);
  });

  test('l\'écart se mesure sur la période précédente de même durée', () {
    final data = ActivityData.from([
      _report(DateTime(2026, 12, 4)),
      _report(DateTime(2026, 12, 2)),
      _report(DateTime(2026, 12, 1)),
      // Semaine précédente : du 22 au 28 novembre.
      _report(DateTime(2026, 11, 25)),
    ], ActivityPeriod.week, now);

    expect(data.previousTotal, 1);
    expect(data.delta, 2);
  });

  test('sans état renvoyé par le service, la répartition reste indisponible', () {
    final data = ActivityData.from([
      _report(DateTime(2026, 12, 4)),
    ], ActivityPeriod.week, now);

    expect(data.statusAvailable, isFalse);
    expect(data.total(ActivityBucket.pending), 0);
    expect(data.total(ActivityBucket.treated), 0);
  });

  test('les états reçus alimentent « en attente » et « traités »', () {
    final data = ActivityData.from([
      _report(DateTime(2026, 12, 4), status: 'transmis'),
      _report(DateTime(2026, 12, 3), status: 'traité'),
      _report(DateTime(2026, 12, 2), status: 'traité'),
    ], ActivityPeriod.week, now);

    expect(data.statusAvailable, isTrue);
    expect(data.total(ActivityBucket.sent), 3);
    expect(data.total(ActivityBucket.pending), 1);
    expect(data.total(ActivityBucket.treated), 2);
  });

  test('le mois est découpé en cinq semaines', () {
    final data = ActivityData.from([
      // Période : du 6 novembre au 5 décembre 2026.
      _report(DateTime(2026, 11, 7)),
      _report(DateTime(2026, 12, 5)),
    ], ActivityPeriod.month, now);

    expect(data.labels, ['S1', 'S2', 'S3', 'S4', 'S5']);
    expect(data.series(ActivityBucket.sent).first, 1);
    expect(data.series(ActivityBucket.sent).last, 1);
    expect(data.total(ActivityBucket.sent), 2);
  });
}
