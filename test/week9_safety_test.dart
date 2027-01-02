import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:policylens/analysis/supabase_analysis_service.dart';
import 'package:policylens/presentation/view_models/lens_view_model.dart';
import 'package:policylens/services/supabase_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

SupabaseClient fixture(http.Response Function(http.Request) respond) =>
    SupabaseClient(
      'https://example.invalid',
      'fixture',
      accessToken: () async => null,
      httpClient: MockClient((request) async => respond(request)),
    );

http.Response jsonReply(http.Request request, Object body, int status) => http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      status,
      request: request,
      headers: {'content-type': 'application/json'},
    );

void main() {
  for (final status in [401, 429, 503]) {
    test('HTTP $status retains both messages across locale changes', () async {
      final client = fixture((request) {
        expect(request.url.path, '/functions/v1/analyze-policy');
        return jsonReply(request, {
          'analysis': {
            'status': 'error',
            'issues': [
              {'message_en': 'Notice $status', 'message_ar': 'تنبيه $status'},
            ],
          },
        }, status);
      });
      addTearDown(client.dispose);
      final m = LensViewModel(service: SupabaseAnalysisService(client));
      m.selectPolicy('privacy');
      m.setSource('text');
      m.setInput('Example text');
      final finished = Completer<void>();
      m.addListener(() {
        if (m.page != 'loading' && !finished.isCompleted) finished.complete();
      });
      m.preview();
      await finished.future.timeout(const Duration(seconds: 5));
      expect(m.page, 'source');
      expect(m.analysisError, 'Notice $status');
      m.language(true);
      expect(m.analysisError, 'تنبيه $status');
    });
  }

  test('private custom report reopens using only saved data', () async {
    final paths = <String>[];
    final client = fixture((request) {
      paths.add(request.url.path);
      expect(request.method, 'GET');
      if (request.url.path == '/rest/v1/policy_evidence') {
        return jsonReply(request, [], 200);
      }
      return jsonReply(request, [
        {
          'saved_at': '2027-01-01T00:00:00Z',
          'analyses': {
            'id': 'report',
            'applications': null,
            'custom_application_name': 'Private label',
            'policy_type': 'privacy',
            'source_type': 'text',
            'status': 'complete',
            'analysis_summary': [
              {'position': 0, 'body_en': 'Review', 'body_ar': 'راجع'},
            ],
          },
        },
      ], 200);
    });
    addTearDown(client.dispose);
    final rows = await SupabaseService(client).savedReports();
    expect(rows.single.$1.application, 'Private label');
    expect(paths, ['/rest/v1/saved_reports', '/rest/v1/policy_evidence']);
  });
}
