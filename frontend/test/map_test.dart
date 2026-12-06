import 'package:flutter_test/flutter_test.dart';
import 'package:vigie_ci_frontend/features/map/data/map_repository.dart';
import 'package:vigie_ci_frontend/core/network/api_clients.dart';
import 'package:vigie_ci_frontend/features/citizen/data/locality.dart';
import 'package:vigie_ci_frontend/core/demo/demo_repositories.dart';
import 'package:vigie_ci_frontend/features/map/data/map_models.dart';
import 'package:vigie_ci_frontend/features/map/presentation/map_vigilance.dart';



void main() {
  _repliDepuisLeReferentiel();
  test('map parser keeps only the three contract levels', () {
    final locality = MapLocalityHealth.fromJson({
      'id': 'locality-1',
      'name': 'Bouaké',
      'latitude': 7.69,
      'longitude': -5.03,
      'district_name': 'Gbêkê',
      'vigilance_level': 'moderate',
      'updated_at': '2026-12-05T10:30:00Z',
      'prevention_messages': [
        {'title': 'Dormez sous moustiquaire'},
      ],
    });

    expect(locality.vigilanceLevel, 'moderate');
    expect(locality.hasHealthData, isTrue);
    expect(locality.preventionTitles, ['Dormez sous moustiquaire']);
    expect(locality.updatedAt, isNotNull);
  });

  test('an unsupported level is not treated as a level', () {
    final locality = MapLocalityHealth.fromJson({
      'id': 'locality-2',
      'name': 'Daloa',
      'latitude': 6.87,
      'longitude': -6.45,
      'vigilance_level': 'critical',
    });

    expect(locality.vigilanceLevel, isNull);
    expect(locality.hasHealthData, isFalse);
    expect(MapVigilance.color(locality.vigilanceLevel), MapVigilance.unknown);
  });

  test('an entry without coordinates is rejected', () {
    expect(
      () => MapLocalityHealth.fromJson({'id': 'x', 'name': 'Sans position'}),
      throwsFormatException,
    );
  });

  test('the demo map covers the three levels and the missing case', () {
    final demo = DemoData.mapLocalities();

    expect(demo, isNotEmpty);
    expect(
      demo.where((item) => !item.hasHealthData).map((item) => item.name),
      contains('San-Pédro'),
    );
    expect(
      demo.every(
        (item) =>
            item.vigilanceLevel == null ||
            MapLocalityHealth.levels.contains(item.vigilanceLevel),
      ),
      isTrue,
    );
  });



}

/// Le service ne publie pas de carte agrégée : on la rebâtit sur le
/// référentiel, qui porte déjà les coordonnées des localités.
void _repliDepuisLeReferentiel() {
  test('la carte de repli place les localités à leurs vraies coordonnées', () {
    final repository = MapRepository(
      surveillanceClient: SurveillanceApiClient(
        baseUrl: 'http://localhost/api/v1/',
      ),
    );

    final points = repository.fromReferential(
      localities: const [
        Locality(
          id: 'l1',
          name: 'Bouaké',
          districtId: 'd1',
          latitude: 7.69385,
          longitude: -5.03031,
        ),
        // Sans coordonnées : on ne lui en invente pas, elle est écartée.
        Locality(id: 'l2', name: 'Inconnue', districtId: 'd1'),
      ],
      districtNames: const {'d1': 'Gbêkê'},
    );

    expect(points.length, 1);
    expect(points.single.name, 'Bouaké');
    expect(points.single.latitude, 7.69385);
    expect(points.single.districtName, 'Gbêkê');
    // Aucun niveau n'est attribué : il viendra du serveur, ou pas du tout.
    expect(points.single.vigilanceLevel, isNull);
    expect(points.single.hasHealthData, isFalse);
  });
}
