import 'package:flutter_test/flutter_test.dart';
import 'package:vigie_ci_frontend/core/network/api_clients.dart';

void main() {
  test('api clients join the base url and the path with one slash', () {
    final client = AuthApiClient(baseUrl: 'http://localhost:8001/api/v1');

    expect(client.dio.options.baseUrl, 'http://localhost:8001/api/v1/');
    expect(
      '${client.dio.options.baseUrl}localities',
      'http://localhost:8001/api/v1/localities',
    );
  });

  test('a base url that already ends with a slash is left untouched', () {
    final client = SurveillanceApiClient(
      baseUrl: 'http://localhost:8002/api/v1/',
    );

    expect(client.dio.options.baseUrl, 'http://localhost:8002/api/v1/');
  });
}
