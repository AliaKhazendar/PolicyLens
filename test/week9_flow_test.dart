import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:policylens/analysis/analysis_service.dart';
import 'package:policylens/analysis/models.dart';
import 'package:policylens/main.dart';
import 'package:policylens/analysis/supabase_analysis_service.dart';
import 'package:policylens/presentation/view_models/lens_view_model.dart';
import 'package:policylens/services/supabase_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const policyUrl = 'https://example.invalid/privacy';
const analysis = {
  'status': 'success',
  'analysis_summary': [
    {'position': 0, 'body_en': 'Uses email', 'body_ar': 'يستخدم البريد'},
  ],
  'report_sections': [
    {
      'position': 0,
      'title_en': 'Data',
      'title_ar': 'البيانات',
      'body_en': 'Email',
      'body_ar': 'البريد',
    },
  ],
  'privacy_concerns': [
    {
      'position': 0,
      'priority': 1,
      'title_en': 'Retention',
      'title_ar': 'الاحتفاظ',
      'example_en': 'Email',
      'example_ar': 'البريد',
      'explanation_en': 'Stored',
      'explanation_ar': 'محفوظ',
      'precaution_en': 'Review',
      'precaution_ar': 'راجع',
    },
  ],
  'policy_evidence': [
    {
      'concern_position': 0,
      'original_excerpt': 'We store email.',
      'source_location': 'Data',
      'wording_en': 'Stored',
      'wording_ar': 'محفوظ',
    },
  ],
  'decision_guidance': {
    'message_en': 'Review retention',
    'message_ar': 'راجع الاحتفاظ',
  },
  'issues': [],
};

void main() {
  for (final storeOnly in [false, true]) {
    test(
      'signed-in policy review and repeat save (store only: $storeOnly)',
      () async {
        final saves = <String>[];
        final calls = <Map<String, dynamic>>[];
        final client = SupabaseClient(
          'https://example.invalid',
          'fixture',
          authOptions: const AuthClientOptions(autoRefreshToken: false),
          httpClient: MockClient((request) async {
            http.Response reply(Object value) => http.Response.bytes(
              utf8.encode(jsonEncode(value)),
              200,
              headers: {'content-type': 'application/json'},
              request: request,
            );
            switch (request.url.path) {
              case '/auth/v1/token':
                return reply({
                  'access_token': 'fixture',
                  'token_type': 'bearer',
                  'expires_in': 3600,
                  'refresh_token': 'fixture',
                  'user': {
                    'id': 'user',
                    'aud': 'authenticated',
                    'created_at': '2026-01-01T00:00:00Z',
                    'email': 'user@example.invalid',
                  },
                });
              case '/rest/v1/applications':
                return reply([
                  {
                    'name_en': 'Example',
                    'name_ar': 'مثال',
                    'privacy_policy_url': storeOnly ? null : policyUrl,
                    'app_store_url': 'https://apps.apple.com/app/id123',
                  },
                ]);
              case '/functions/v1/analyze-policy':
                calls.add(jsonDecode(request.body) as Map<String, dynamic>);
                return reply({
                  'id': 'report-${calls.length}',
                  'application': 'Example',
                  'policy_type': 'both',
                  'analysis': analysis,
                  'source_document': {'source_type': 'url', 'url': policyUrl},
                });
              case '/rest/v1/saved_reports':
                if (request.method == 'POST') {
                  saves.add(jsonDecode(request.body)['analysis_id'] as String);
                  return reply([]);
                }
                return reply([
                  for (final id in saves.reversed)
                    {
                      'saved_at': '2026-01-01T00:00:00Z',
                      'analyses': {
                        ...analysis,
                        'id': id,
                        'status': 'complete',
                        'applications': {'name_en': 'Example'},
                        'policy_type': 'both',
                        'source_type': 'url',
                        'source_url': policyUrl,
                        'analysis_issues': [],
                      },
                    },
                ]);
              case '/rest/v1/policy_evidence':
                return reply([]);
              default:
                throw StateError(request.url.path);
            }
          }),
        );
        addTearDown(client.dispose);
        final service = SupabaseService(client);
        final auth = await service.signInWithPassword(
          email: 'user@example.invalid',
          password: 'fixture',
        );
        expect(auth.session, isNotNull);
        final m = LensViewModel(
          supabaseService: service,
          service: SupabaseAnalysisService(client),
        );
        await m.preloadStartupData();
        expect(m.guest, isFalse);
        for (var n = 1; n <= 2; n++) {
          m.selectTab(1);
          m.updateQuery('مثال');
          m.selectApp(m.results.single);
          m.selectPolicy('both');
          m.preview();
          await waitForModel(m, () => m.page != "loading");
          expect(m.page, 'report');
          expect(calls.last['policy_type'], 'both');
          if (storeOnly) {
            expect(calls.last['source_type'], 'automatic');
          } else {
            expect(calls.last['source_urls'], {'privacy': policyUrl});
          }
          expect(m.isSaved, isFalse);
          await m.save();
          expect(saves.last, 'report-$n');
          m.selectTab(2);
          await waitForModel(m, () => !m.loadingSaved);
          expect(m.saved, hasLength(n));
          m.openSaved(m.saved.first);
          expect(m.report.id, 'report-$n');
          expect(m.report.summary.single.ar, 'يستخدم البريد');
          expect(calls, hasLength(n));
        }
      },
    );
  }

  testWidgets('review a bilingual report and inspect original evidence', (
    tester,
  ) async {
    final m = LensViewModel(service: _FixtureAnalysis());
    m.enter(false);
    m.selectPolicy('both');
    m.preview();
    await tester.pumpWidget(
      MaterialApp(home: LensScope(model: m, child: const LensShell())),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining(m.report.summary.first.en), findsOneWidget);
    m.language(true);
    await tester.pumpAndSettle();
    expect(find.textContaining(m.report.summary.first.ar), findsOneWidget);
    m.language(false);
    m.openConcern(0);
    await tester.pumpAndSettle();
    final evidence = find.text('Relevant wording and source');
    await tester.ensureVisible(evidence);
    await tester.tap(evidence);
    await tester.pumpAndSettle();
    expect(find.text('We store email.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}

class _FixtureAnalysis implements AnalysisService {
  @override
  Future<AnalysisReport> analyze(AnalysisRequest request) async {
    return SupabaseAnalysisService.decodeReport({
      'application': request.application,
      'policy_type': request.policy.name,
      'source_document': {'source_type': 'url', 'url': policyUrl},
      'analysis': analysis,
    });
  }
}

Future<void> waitForModel(LensViewModel model, bool Function() ready) async {
  final done = Completer<void>();
  void check() {
    if (ready() && !done.isCompleted) done.complete();
  }

  model.addListener(check);
  check();
  try {
    await done.future.timeout(const Duration(seconds: 5));
  } finally {
    model.removeListener(check);
  }
}
