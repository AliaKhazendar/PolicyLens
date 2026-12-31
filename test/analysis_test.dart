import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:policylens/analysis/analysis_service.dart';
import 'package:policylens/analysis/analysis_session.dart';
import 'package:policylens/analysis/mock_analysis_service.dart';
import 'package:policylens/analysis/models.dart';
import 'package:policylens/main.dart';
import 'package:policylens/presentation/view_models/lens_view_model.dart';

class PendingService implements AnalysisService {
  final requests = <Completer<AnalysisReport>>[];

  @override
  Future<AnalysisReport> analyze(AnalysisRequest request) {
    final result = Completer<AnalysisReport>();
    requests.add(result);
    return result.future;
  }
}

void main() {
  const mock = MockAnalysisService();
  AnalysisRequest request(PolicySource source, [String input = '']) =>
      AnalysisRequest(
        application: 'Facebook',
        policy: PolicyType.privacy,
        source: source,
        input: input,
      );

  test('Validation depends on the selected source', () {
    expect(request(PolicySource.sample).isValid, isTrue);
    expect(request(PolicySource.text, '   ').isValid, isFalse);
    expect(request(PolicySource.text, 'Terms').isValid, isTrue);
    expect(request(PolicySource.url, 'https://.example.com').isValid, isFalse);
    expect(request(PolicySource.url, 'https://example.com').isValid, isTrue);
    expect(
      request(
        PolicySource.store,
        'https://apps.apple.com/us/app/example/id123456789',
      ).isValid,
      isTrue,
    );
    expect(
      request(
        PolicySource.store,
        'https://play.google.com/store/apps/details?id=com.example.app',
      ).isValid,
      isTrue,
    );
    expect(
      request(
        PolicySource.store,
        'https://play.google.com/store/apps/details',
      ).isValid,
      isFalse,
    );
    expect(
      request(
        PolicySource.store,
        'https://example.com/store/apps/details?id=com.example.app',
      ).isValid,
      isFalse,
    );
    expect(
      request(
        PolicySource.store,
        'https://apps.apple.com/us/app/example',
      ).isValid,
      isFalse,
    );
  });

  test('Invalid input never produces a fallback sample', () async {
    await expectLater(
      mock.analyze(request(PolicySource.url, 'invalid')),
      throwsArgumentError,
    );
    await expectLater(
      mock.analyze(request(PolicySource.text)),
      throwsArgumentError,
    );
  });

  test('Mock reports use only sample content for every source', () async {
    final sample = await mock.analyze(request(PolicySource.sample));
    for (final input in [
      request(PolicySource.url, 'https://example.com/private'),
      request(PolicySource.text, 'Unique submitted policy text'),
      request(
        PolicySource.store,
        'https://play.google.com/store/apps/details?id=com.example.app',
      ),
    ]) {
      final report = await mock.analyze(input);
      expect(report.isDemo, isTrue);
      expect(report.source, PolicySource.sample);
      expect(report.summary, sample.summary);
      expect(report.sections, sample.sections);
      expect(report.concerns, sample.concerns);
      expect(report.guidance.message.en, sample.guidance.message.en);
      expect(report.concerns.every((c) => !c.evidence.verified), isTrue);
      expect(() => report.concerns.clear(), throwsUnsupportedError);
    }
  });

  test('Catalog apps only show bilingual reports for curated examples', () {
    final model = LensViewModel();
    addTearDown(model.dispose);
    model.enter(true);
    for (final app in demoApplications) {
      if (!reportExamples.containsKey(app.name)) {
        model.openSample(app);
        expect(model.page, 'source');
        expect(model.error, 'unavailable');
        continue;
      }
      final privacy = mock.sample(app.name, PolicyType.privacy);
      final terms = mock.sample(app.name, PolicyType.terms);
      expect(privacy.summary[1].en, isNot(terms.summary[1].en));
      expect(terms.summary[1].ar, contains('الشروط'));
      expect(privacy.application, app.name);
      expect(privacy.concerns.map((c) => c.priority), [1, 2, 0]);
      for (final text in [
        ...privacy.summary,
        privacy.guidance.message,
        for (final c in privacy.concerns) ...[
          c.title,
          c.explanation,
          c.example,
          c.precaution,
          c.evidence.wording,
        ],
      ]) {
        expect(text.resolve(false), matches(RegExp('[A-Za-z]')));
        expect(text.resolve(true), matches(RegExp('[ء-ي]')));
      }
    }
  });

  testWidgets('Unsupported previews explain availability in both languages', (
    tester,
  ) async {
    await tester.pumpWidget(const PolicyLensApp());
    final model = tester.widget<LensScope>(find.byType(LensScope)).notifier!;
    model.enter(true);
    model.selectApp(
      demoApplications.firstWhere((a) => !reportExamples.containsKey(a.name)),
    );
    model.selectPolicy('terms');
    model.preview();
    await tester.pumpAndSettle();
    expect(model.page, 'source');
    expect(find.textContaining('No demo report'), findsOneWidget);
    model.language(true);
    await tester.pumpAndSettle();
    expect(find.textContaining('لا يتوفر تقرير تجريبي'), findsOneWidget);
    expect(model.saved, isEmpty);
  });

  test('A delayed older response cannot replace a newer preview', () async {
    final service = PendingService();
    final session = AnalysisSession(service);
    final first = session.start(request(PolicySource.sample));
    final second = session.start(request(PolicySource.text, 'New input'));
    expect(session.advance(), AnalysisStatus.reviewing);
    expect(session.advance(), AnalysisStatus.opening);
    expect(session.advance(), AnalysisStatus.opening);
    final current = mock.sample('Facebook', PolicyType.privacy);
    service.requests.last.complete(current);
    await second;
    service.requests.first.complete(mock.sample('Instagram', PolicyType.terms));
    await first;
    expect(session.advance(), AnalysisStatus.complete);
    expect(session.report, same(current));
  });

  test('Analysis session completes as soon as a response arrives', () async {
    final service = PendingService();
    final session = AnalysisSession(service);
    final pending = session.start(request(PolicySource.text, 'Policy text'));
    service.requests.single.complete(mock.sample('Facebook', PolicyType.privacy));
    await pending;
    expect(session.status, AnalysisStatus.complete);
    expect(session.report.application, 'Facebook');
  });

  test('Service failure returns to source without showing a report', () async {
    final service = PendingService();
    final model = LensViewModel(service: service);
    addTearDown(model.dispose);
    model.selectPolicy('privacy');
    model.preview();
    service.requests.single.completeError(StateError('preview unavailable'));
    await Future<void>.delayed(Duration.zero);
    model.advance();
    expect(model.page, 'source');
    expect(model.error, 'analysis');
  });

  testWidgets('Demo notice follows the locale and the saved snapshot', (
    tester,
  ) async {
    await tester.pumpWidget(const PolicyLensApp());
    final model = tester.widget<LensScope>(find.byType(LensScope)).notifier!;
    model.enter(false);
    model.selectPolicy('terms');
    model.setSource('text');
    model.setInput('Unique submitted policy text');
    model.preview();
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.textContaining('Illustrative demo data'), findsOneWidget);
    expect(find.textContaining('Unique submitted'), findsNothing);
    final original = model.report;
    model.save();
    model.selectTab(2);
    model.openSample(
      demoApplications.singleWhere((a) => a.name == 'Instagram'),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Illustrative demo data'), findsOneWidget);
    expect(model.report.application, 'Instagram');
    model.back();
    model.openSaved(model.saved.single);
    model.language(true);
    await tester.pumpAndSettle();
    expect(model.report, same(original));
    expect(find.textContaining('بيانات تجريبية توضيحية'), findsOneWidget);
    expect(find.textContaining('تصف الشروط النموذجية'), findsOneWidget);
    model.openConcern(0);
    await tester.pumpAndSettle();
    expect(find.textContaining('بيانات تجريبية توضيحية'), findsOneWidget);
    expect(find.text('قد يخصص النشاط الإعلانات.'), findsOneWidget);
  });
}
