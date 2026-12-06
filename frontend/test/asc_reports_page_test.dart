import 'package:flutter_test/flutter_test.dart';
import 'package:vigie_ci_frontend/features/asc/data/asc_models.dart';

void main() {
  const entry = {
    'id': '0f2c1d4e-0000-4000-8000-000000000001',
    'syndrome_id': '0f2c1d4e-0000-4000-8000-000000000002',
    'locality_id': '0f2c1d4e-0000-4000-8000-000000000003',
    'onset_date': '2026-12-04',
    'created_at': '2026-12-04T09:12:00Z',
    'vigilance_level': 'moderate',
  };

  test('la réponse paginée du service est lue', () {
    final page = AscReportsPage.fromJson({
      'items': [entry],
      'total': 42,
      'page': 2,
      'page_size': 20,
      'total_pages': 3,
    });

    expect(page.items.single.vigilanceLevel, 'moderate');
    expect(page.total, 42);
    expect(page.page, 2);
    expect(page.pageSize, 20);
    expect(page.totalPages, 3);
  });

  test('un tableau brut est refusé plutôt que lu de travers', () {
    expect(
      () => AscReportsPage.fromJson([entry]),
      throwsA(isA<FormatException>()),
    );
  });

  test('les compteurs manquants retombent sur la page reçue', () {
    final page = AscReportsPage.fromJson({
      'items': [entry, entry],
    });

    expect(page.items.length, 2);
    expect(page.total, 2);
    expect(page.page, 1);
    expect(page.totalPages, 1);
  });

  test('aucun état de traitement n\'est inventé', () {
    final page = AscReportsPage.fromJson({
      'items': [entry],
    });

    expect(page.items.single.status, isNull);
  });
}
