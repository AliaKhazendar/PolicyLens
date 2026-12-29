import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:policylens/services/supabase_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  const url = 'https://project.invalid';
  const key = 'sb_publishable_example';

  test('missing configuration keeps demo mode', () async {
    expect(await SupabaseService.initialize(url: '', key: ''), isNull);
  });

  test('invalid configuration fails before SDK initialization', () async {
    for (final (endpoint, token) in [
      (url, ''),
      ('', key),
      ('http://project.invalid', key),
      (url, 'not-publishable'),
      (url, 'sb_secret_invalid'),
    ]) {
      await expectLater(
        SupabaseService.initialize(url: endpoint, key: token),
        throwsFormatException,
      );
    }
  });

  for (final (status, body) in [
    (200, '[{"id":"example"}]'),
    (200, '[]'),
    (403, '{"message":"denied"}'),
  ]) {
    test('read-only catalog check handles $status $body', () async {
      final requests = <http.Request>[];
      final client = SupabaseClient(
        url,
        key,
        accessToken: () async => null,
        httpClient: MockClient((request) async {
          requests.add(request);
          return http.Response(
            body,
            status,
            request: request,
            headers: {'content-type': 'application/json'},
          );
        }),
      );
      addTearDown(client.dispose);
      final check = SupabaseService(client).checkCatalog();
      if (status == 403) {
        await expectLater(check, throwsA(isA<PostgrestException>()));
      } else {
        expect(await check, body != '[]');
      }
      final request = requests.single;
      expect(request.method, 'GET');
      expect(request.url.path, '/rest/v1/applications');
      expect(request.url.queryParameters, {
        'select': 'id,name_en',
        'order': 'name_en.asc.nullslast',
      });
      expect(request.headers['apikey'], key);
    });
  }
}
