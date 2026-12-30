import 'package:flutter_test/flutter_test.dart';
import 'package:policylens/main.dart';
import 'package:policylens/presentation/view_models/lens_view_model.dart';
import 'package:policylens/services/supabase_service.dart';

class _TestSupabaseService implements SupabaseService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('App injects the Supabase service into the view model', (
    tester,
  ) async {
    final service = _TestSupabaseService();
    await tester.pumpWidget(PolicyLensApp(supabaseService: service));
    final scope = tester.widget<LensScope>(find.byType(LensScope));
    expect(scope.notifier!.supabaseService, same(service));
  });

  testWidgets('Guest can explore from the welcome flow', (tester) async {
    await tester.pumpWidget(const PolicyLensApp());
    final scope = tester.widget<LensScope>(find.byType(LensScope));
    expect(scope.notifier!.supabaseService, isNull);
    await tester.pump();
    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue as Guest'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome to PolicyLens'), findsOneWidget);
    await tester.tap(find.text('Explore').last);
    await tester.pumpAndSettle();
    expect(find.text('Explore apps'), findsOneWidget);
  });

  test('Search supports partial and Arabic application names', () {
    final model = LensViewModel();
    model.updateQuery('FACE');
    expect(model.results.single.name, 'Facebook');
    model.updateQuery('فيس');
    expect(model.results.single.name, 'Facebook');
    model.updateQuery('unknown');
    expect(model.results, isEmpty);
    model.dispose();
  });
}
