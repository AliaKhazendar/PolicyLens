import 'package:flutter_test/flutter_test.dart';
import 'package:policylens/main.dart';
import 'package:policylens/presentation/screens/screens.dart';
import 'package:policylens/presentation/view_models/lens_view_model.dart';

void main() {
  late LensViewModel model;
  setUp(() => model = LensViewModel());
  tearDown(() => model.dispose());

  test('Guest history prompt returns to Explore without signing in', () {
    model.enter(true);
    model.selectTab(1);
    model.selectTab(2);
    expect(model.page, 'guestPrompt');
    expect(model.showNavigation, isFalse);
    model.back();
    expect((model.page, model.tab, model.guest), ('explore', 1, true));
  });

  test('Back from guest profile restores the page and selected tab', () {
    model.enter(true);
    model.selectTab(1);
    model.selectApp(demoApplications.first);
    model.selectTab(3);
    expect((model.page, model.tab), ('profile', 3));
    model.back();
    expect((model.page, model.tab), ('details', 1));
    model.back();
    expect((model.page, model.tab), ('explore', 1));
    model.back();
    expect((model.page, model.tab), ('home', 0));
  });

  test('Back cannot enter Home from splash or after logout', () async {
    model.back();
    expect(model.page, 'splash');
    model.enter(false);
    await model.logout();
    model.go('login');
    model.back();
    model.back();
    expect(model.page, 'welcome');
  });

  test('English and Arabic queries respect category in either locale', () {
    for (final arabic in [false, true]) {
      model.language(arabic);
      final category = demoApplications.first.category;
      model.selectCategory(category);
      for (final query in ['  FaCe  ', ' فيس ']) {
        model.updateQuery(query);
        expect(model.results.single.name, 'Facebook');
      }
      model.updateQuery('Netflix');
      expect(model.results, isEmpty);
      model.selectCategory(category);
      expect(model.results.single.name, 'Netflix');
    }
  });

  for (final (source, input) in [
    ('text', '  \n '),
    ('url', ''),
    ('url', 'example.com/privacy'),
    ('url', 'ftp://example.com'),
    ('url', 'https://example..com/privacy'),
  ]) {
    test('Reject invalid $source input "$input" and allow correction', () {
      model.selectPolicy('privacy');
      model.setSource(source);
      model.setInput(input);
      model.preview();
      expect((model.page, model.error), ('source', source));
      model.setInput(source == 'url' ? 'https://example.com' : 'Policy text');
      model.preview();
      expect((model.page, model.error), ('loading', null));
    });
  }

  testWidgets('Preview opens report, guest save and details return via Back', (
    tester,
  ) async {
    await tester.pumpWidget(const PolicyLensApp());
    final app = tester.widget<LensScope>(find.byType(LensScope)).notifier!;
    app.enter(true);
    app.selectApp(demoApplications.first);
    app.selectPolicy('privacy');
    await tester.pumpAndSettle();
    final preview = find.text('Preview analysis');
    await tester.ensureVisible(preview);
    await tester.tap(preview);
    await tester.pump();
    expect(find.byType(AnalysisLoadingScreen), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.byType(AnalysisReportScreen), findsOneWidget);

    Future<void> backTo(Type screen) async {
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(screen), findsOneWidget);
    }

    app.save();
    await tester.pumpAndSettle();
    expect(find.byType(GuestRegistrationPromptScreen), findsOneWidget);
    expect(app.saved, isEmpty);
    await backTo(AnalysisReportScreen);
    app.openConcern(0);
    await tester.pumpAndSettle();
    expect(find.byType(ConcernClauseDetailsScreen), findsOneWidget);
    app.go('verify');
    await tester.pumpAndSettle();
    expect(find.byType(SourceVerificationScreen), findsOneWidget);
    await backTo(ConcernClauseDetailsScreen);
    await backTo(AnalysisReportScreen);
    await backTo(PolicySourceScreen);
  });
}
