import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:policylens/analysis/analysis_service.dart';
import 'package:policylens/analysis/models.dart';
import 'package:policylens/main.dart';
import 'package:policylens/presentation/view_models/lens_view_model.dart';
import 'package:policylens/services/supabase_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

User user(String id) => User(
  id: id,
  appMetadata: const {},
  userMetadata: {'full_name': id},
  aud: 'authenticated',
  createdAt: '2027-01-01T00:00:00Z',
);

AnalysisReport report(String id) => AnalysisReport(
  id: id,
  application: 'Private $id',
  policy: PolicyType.privacy,
  source: PolicySource.text,
  summary: [LocalizedText(id, id)],
  sections: [],
  concerns: [],
  guidance: const DecisionGuidance(LocalizedText('Review', 'راجع')),
);

typedef History = List<(AnalysisReport, DateTime)>;
History rows(String id) => [(report(id), DateTime.utc(2027))];

class Accounts extends Fake implements SupabaseService {
  final events = StreamController<AuthChangeEvent>.broadcast(sync: true);
  @override
  User? currentUser = user('A');
  @override
  DateTime? sessionExpiry;
  @override
  Stream<AuthChangeEvent> get authChanges => events.stream;
  final histories = <Completer<History>>[];
  final saves = <Completer<void>>[];
  final removal = Completer<void>();
  Future<void> Function()? signOutAction;

  void switchTo(String? id) {
    currentUser = id == null ? null : user(id);
    events.add(
      id == null ? AuthChangeEvent.signedOut : AuthChangeEvent.signedIn,
    );
  }

  @override
  Future<void> signOut() async {
    if (signOutAction != null) return signOutAction!();
    switchTo(null);
  }

  @override
  Future<History> savedReports() {
    histories.add(Completer<History>());
    return histories.last.future;
  }

  @override
  Future<void> saveReport(String id) {
    saves.add(Completer<void>());
    return saves.last.future;
  }

  @override
  Future<void> removeReport(String id) => removal.future;
}

class Pending implements AnalysisService {
  final requests = <Completer<AnalysisReport>>[];
  @override
  Future<AnalysisReport> analyze(AnalysisRequest request) {
    requests.add(Completer<AnalysisReport>());
    return requests.last.future;
  }
}

Future<void> settle() => Future<void>.delayed(Duration.zero);

void main() {
  late Accounts accounts;
  late Pending analysis;
  late LensViewModel m;
  setUp(() {
    accounts = Accounts();
    analysis = Pending();
    m = LensViewModel(supabaseService: accounts, service: analysis);
  });
  tearDown(() async {
    m.dispose();
    await accounts.events.close();
  });

  Future<void> showReport(String id) async {
    m.selectPolicy('privacy');
    m.setSource('text');
    m.setInput('Private text $id');
    m.preview();
    analysis.requests.last.complete(report(id));
    await settle();
    expect(m.report.id, id);
  }

  testWidgets('switching on the same screen discards account form text', (
    tester,
  ) async {
    m.go('account');
    await tester.pumpWidget(
      MaterialApp(home: LensScope(model: m, child: const LensShell())),
    );
    await tester.enterText(find.byType(TextField).last, 'a@example.invalid');
    expect(find.text('a@example.invalid'), findsOneWidget);
    // Return to the same route before Flutter has built an intervening frame.
    accounts.switchTo('B');
    m.go('account');
    await tester.pump();
    expect(find.text('a@example.invalid'), findsNothing);
    expect(m.name, 'B');
    await m.logout();
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(m.page, 'welcome');
    expect(find.byType(TextField), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  test(
    'logout drops report, private input, bookmarks and route history',
    () async {
      final load = m.loadSaved();
      accounts.histories.single.complete(rows('A'));
      await load;
      m.updateQuery('Private A');
      m.enterCustomPolicy();
      m.openSaved('A');
      m.updateHistory('history A');
      m.filterHistory('A');
      m.setInput('secret A');
      m.go('account');
      await m.logout();
      expect(m.page, 'welcome');
      expect(m.guest, isTrue);
      expect(m.saved, isEmpty);
      expect(m.savedDates, isEmpty);
      expect(m.selected.name, isNot('Private A'));
      expect([
        m.name,
        m.query,
        m.input,
        m.historyQuery,
        m.historyFilter,
      ], everyElement(isEmpty));
      expect(m.status, AnalysisStatus.preparing);
      expect(() => m.report, throwsStateError);
      m.go('login');
      m.back();
      m.back();
      expect(m.page, 'welcome');
    },
  );

  test(
    'A analysis arriving during B analysis cannot advance or replace B',
    () async {
      m.preview();
      accounts.switchTo('B');
      m.preview();
      analysis.requests.first.complete(report('A'));
      await settle();
      expect(m.page, 'loading');
      expect(m.status, AnalysisStatus.preparing);
      analysis.requests.last.complete(report('B'));
      await settle();
      expect(m.page, 'report');
      expect(m.report.id, 'B');
      expect(m.name, 'B');
    },
  );

  test('signing back into A cannot revive its previous session', () async {
    m.preview();
    final history = m.loadSaved();
    await m.logout();
    accounts.switchTo('A');
    accounts.histories.last.complete(rows('fresh'));
    accounts.histories.first.complete(rows('old'));
    analysis.requests.first.complete(report('old'));
    await history;
    await settle();
    expect(m.saved, ['fresh']);
    expect(m.page, 'home');
    expect(() => m.report, throwsStateError);
  });

  test(
    'SDK account changes before queued auth event invalidate old results',
    () async {
      final old = m.loadSaved();
      accounts.currentUser = user('B');
      accounts.histories.first.complete(rows('A'));
      await old;
      expect(m.name, 'B');
      expect(m.saved, isEmpty);
      expect(m.loadingSaved, isTrue);
    },
  );

  test('an expired restored account cannot open private history', () async {
    accounts.sessionExpiry = DateTime.utc(2000);
    final restored = LensViewModel(supabaseService: accounts);
    addTearDown(restored.dispose);
    await restored.loadSaved();
    restored.back();
    expect(restored.page, 'welcome');
    expect(restored.guest, isTrue);
    expect(accounts.histories, isEmpty);
  });

  test('old history cannot overwrite B or release its busy flag', () async {
    final old = m.loadSaved();
    accounts.switchTo('B');
    accounts.histories.first.complete(rows('A'));
    await old;
    expect(m.loadingSaved, isTrue);
    expect(m.saved, isEmpty);
    accounts.histories.last.complete(rows('B'));
    await settle();
    expect(m.saved, ['B']);
  });

  test('old history error after A to B to A is ignored', () async {
    final first = m.loadSaved();
    accounts.switchTo('B');
    accounts.switchTo('A');
    accounts.histories.last.complete(rows('new A'));
    accounts.histories[1].complete(rows('B'));
    accounts.histories.first.completeError(StateError('old A'));
    await first;
    await settle();
    expect(m.saved, ['new A']);
    expect(m.historyError, isNull);
    expect(m.error, isNull);
  });

  test('late bookmark completion cannot insert A or release B save', () async {
    await showReport('A');
    final old = m.save();
    accounts.switchTo('B');
    await showReport('B');
    final current = m.save();
    accounts.saves.first.complete();
    await old;
    expect(m.savingReport, isTrue);
    expect(m.saved, isEmpty);
    accounts.saves.last.complete();
    await current;
    expect(m.saved, ['B']);
  });

  test('late removal cannot navigate B away from a report', () async {
    final load = m.loadSaved();
    accounts.histories.first.complete(rows('A'));
    await load;
    m.openSaved('A');
    final old = m.removeSaved();
    accounts.switchTo('B');
    await showReport('B');
    accounts.removal.complete();
    await old;
    expect(m.page, 'report');
    expect(m.report.id, 'B');
  });

  test(
    'logout failure with active session clears report and allows retry',
    () async {
      await showReport('A');
      accounts.signOutAction = () async => throw StateError('offline');
      await m.logout();
      expect(m.guest, isFalse);
      expect(m.page, 'profile');
      expect(m.error, 'logout');
      expect(m.input, isEmpty);
      expect(m.status, AnalysisStatus.preparing);
      accounts.signOutAction = null;
      await m.logout();
      expect(m.page, 'welcome');
      expect(m.error, isNull);
    },
  );

  test('remote error after local logout leaves no private route', () async {
    accounts.signOutAction = () async {
      accounts.currentUser = null;
      throw StateError('remote failure');
    };
    await m.logout();
    m.back();
    expect(m.guest, isTrue);
    expect(m.page, 'welcome');
  });

  test('late logout failure cannot sign out B', () async {
    final pending = Completer<void>();
    accounts.signOutAction = () => pending.future;
    final old = m.logout();
    accounts.switchTo('B');
    await showReport('B');
    pending.completeError(StateError('old session'));
    await old;
    expect(m.report.id, 'B');
    expect(m.error, isNull);
    expect(m.name, 'B');
  });

  test(
    'refresh preserves current state, expiry clears it and blocks Back',
    () async {
      await showReport('A');
      accounts.events.add(AuthChangeEvent.tokenRefreshed);
      expect(m.report.id, 'A');
      accounts.sessionExpiry = DateTime.utc(2000);
      accounts.events.addError(StateError('expired'));
      m.back();
      expect(m.page, 'welcome');
      expect(m.input, isEmpty);
      expect(m.status, AnalysisStatus.preparing);
    },
  );

  test(
    '401 invalidates current session, stale 401 cannot invalidate B',
    () async {
      const rejected = AnalysisFailureException('Unauthorized', null, true);
      m.preview();
      accounts.switchTo('B');
      analysis.requests.first.completeError(rejected);
      await settle();
      expect(m.name, 'B');
      m.preview();
      analysis.requests.last.completeError(rejected);
      await settle();
      expect(m.guest, isTrue);
      expect(m.page, 'welcome');
    },
  );
}
