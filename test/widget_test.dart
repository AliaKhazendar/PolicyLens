import 'package:flutter_test/flutter_test.dart';
import 'package:policylens/main.dart';
import 'package:policylens/presentation/view_models/lens_view_model.dart';
import 'package:policylens/analysis/models.dart';
import 'package:policylens/services/supabase_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _TestSupabaseService extends Fake implements SupabaseService {
  @override
  User? currentUser;

  @override
  Stream<AuthChangeEvent> get authChanges => const Stream.empty();

  @override
  DateTime? get sessionExpiry => null;

  @override
  Future<void> signOut() async => currentUser = null;

  @override
  Future<AuthResponse> signInWithPassword({
    required String email,
    required String password,
  }) => throw UnsupportedError('Offline test');

  @override
  Future<AuthResponse> signUp({
    required String email,
    required String password,
    required String fullName,
  }) => throw UnsupportedError('Offline test');

  @override
  Future<bool> checkCatalog() async => false;

  @override
  Future<List<Map<String, dynamic>>> readCatalog() async => [];
}

void main() {
  test('Restored session can return Home only until sign-out', () async {
    final service = _TestSupabaseService()
      ..currentUser = const User(
        id: 'test',
        appMetadata: {},
        userMetadata: {},
        aud: 'authenticated',
        createdAt: '2026-01-01T00:00:00Z',
      );
    final model = LensViewModel(supabaseService: service);
    addTearDown(model.dispose);
    expect(model.page, 'home');
    model.selectTab(1);
    model.back();
    expect(model.page, 'home');
    model.selectApp(demoApplications.first);
    await model.logout();
    expect(service.currentUser, isNull);
    model.back();
    expect(model.page, 'welcome');
  });

  testWidgets('App injects the Supabase service into the view model', (
    tester,
  ) async {
    final service = _TestSupabaseService();
    await tester.pumpWidget(PolicyLensApp(supabaseService: service));
    final scope = tester.widget<LensScope>(find.byType(LensScope));
    expect(scope.notifier!.supabaseService, same(service));
    expect(scope.notifier!.page, 'splash');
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
