import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:policylens/main.dart';
import 'package:policylens/presentation/view_models/lens_view_model.dart';

void main() {
  testWidgets('Finance and banking can be browsed from Explore', (
    tester,
  ) async {
    await tester.pumpWidget(const PolicyLensApp());
    final model = tester.widget<LensScope>(find.byType(LensScope)).notifier!;
    model.enter(true);
    model.selectTab(1);
    await tester.pumpAndSettle();
    expect(find.text('540 applications'), findsOneWidget);
    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Finance and banking').last);
    await tester.pumpAndSettle();
    expect(model.category, 'Finance and banking');
    expect(
      model.results.every((app) => model.isFinanceCategory(app.category)),
      isTrue,
    );
    expect(model.results, isNotEmpty);
  });

  testWidgets('Typing in Explore immediately displays matching applications', (
    tester,
  ) async {
    await tester.pumpWidget(const PolicyLensApp());
    final model = tester.widget<LensScope>(find.byType(LensScope)).notifier!;
    model.enter(true);
    model.selectTab(1);
    await tester.pumpAndSettle();
    final search = find.byType(TextField);
    await tester.tap(search);
    await tester.pumpAndSettle();
    for (final value in ['F', 'Fa', 'Fac', 'Face']) {
      tester.testTextInput.enterText(value);
      await tester.pumpAndSettle();
      expect(find.text('Search results'), findsOneWidget);
      expect(FocusManager.instance.primaryFocus?.hasFocus, isTrue);
    }
    expect(find.text('Search results'), findsOneWidget);
    expect(find.text('Facebook'), findsOneWidget);
    expect(find.text('Instagram'), findsNothing);
    await tester.enterText(search, 'Unlisted app');
    await tester.pumpAndSettle();
    expect(find.text('Paste policy URL'), findsOneWidget);
  });

  test('Categories cover the entire catalog', () {
    final model = LensViewModel();
    addTearDown(model.dispose);
    expect(demoApplications, hasLength(540));
    expect(
      model.categories.any(
        (category) => category.$1 == 'Banking and investing',
      ),
      isTrue,
    );
    model.updateQuery('banking');
    expect(model.results, isNotEmpty);
    expect(
      model.results.every(
        (app) => app.category.toLowerCase().contains('banking'),
      ),
      isTrue,
    );
    model.updateQuery('');
    expect(model.categories.map((category) => category.$1).toSet(), {
      ...demoApplications.map((app) => app.category),
      'Finance and banking',
    });
    for (final category in model.categories) {
      model.selectCategory(category.$1);
      expect(model.results, isNotEmpty);
      if (category.$1 == 'Finance and banking') {
        expect(
          model.results.any((app) => app.category == 'Banking and investing'),
          isTrue,
        );
      } else {
        expect(
          model.results.every((app) => app.category == category.$1),
          isTrue,
        );
      }
      model.selectCategory(category.$1);
    }
  });

  test('Unmatched search opens the URL source for a custom application', () {
    final model = LensViewModel();
    addTearDown(model.dispose);
    model.updateQuery('Example app');
    expect(model.results, isEmpty);
    model.enterCustomPolicy();
    expect(model.page, 'source');
    expect(model.source, 'url');
    expect(model.selected.name, 'Example app');
    expect(model.input, isEmpty);
  });
}
