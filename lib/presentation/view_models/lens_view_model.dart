import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthChangeEvent, AuthException, PostgrestException, User;

import '../../analysis/analysis_service.dart';
import '../../analysis/analysis_session.dart';
import '../../analysis/mock_analysis_service.dart';
import '../../analysis/supabase_analysis_service.dart';
import '../../analysis/models.dart';
import '../../core/theme/design.dart';
import '../../services/supabase_service.dart';

part 'application_catalog.dart';

class DemoApplication {
  const DemoApplication(this.name, this.category, this.arName, this.arCategory);
  final String name, category, arName, arCategory;
  String title(bool ar) => ar ? arName : name;
  String subtitle(bool ar) => ar ? arCategory : category;
}

class LensViewModel extends ChangeNotifier {
  LensViewModel({
    this.supabaseService,
    AnalysisService service = const MockAnalysisService(),
  }) : _analysisService = service,
       _analysis = AnalysisSession(service),
       _usesDemoService = service is MockAnalysisService {
    if (supabaseService == null) _applications.addAll(demoApplications);
    if (supabaseService != null) {
      _syncAccount(startup: true);
      _authSubscription = supabaseService!.authChanges.listen(
        (event) => _syncAccount(signedOut: event == AuthChangeEvent.signedOut),
        // Stream errors can belong to an earlier refresh. Trust current SDK state.
        onError: (Object error) => _syncAccount(),
      );
    }
  }

  StreamSubscription<AuthChangeEvent>? _authSubscription;
  Timer? _expiryTimer;
  String? _owner;
  int _epoch = 0;
  int get accountEpoch => _epoch;
  bool _disposed = false;
  bool signingOut = false;

  User? get _activeUser {
    final expiry = supabaseService?.sessionExpiry;
    if (expiry != null && !expiry.isAfter(DateTime.now())) return null;
    return supabaseService?.currentUser;
  }

  void _clearAccount() {
    _epoch++;
    _expiryTimer?.cancel();
    _analysis.clear();
    final service = _analysisService;
    if (service is SupabaseAnalysisService) service.invalidatePendingLookups();
    _snapshots.clear();
    savedDates.clear();
    _stack.clear();
    _openedSavedKey = null;
    _analysisFailure = null;
    historyError = error = null;
    loadingSaved = savingReport = signingOut = false;
    input = query = historyQuery = historyFilter = category = name = '';
    policy = 'privacy';
    source = 'automatic';
    selected = _applications.firstOrNull ?? demoApplications.first;
    concern = tab = 0;
    _guestAccess = false;
    _owner = null;
    guest = true;
    page = 'welcome';
  }

  void _syncAccount({bool startup = false, bool signedOut = false}) {
    if (_disposed) return;
    final user = _activeUser;
    final changed = user?.id != _owner || (signedOut && _owner != null);
    if (changed ||
        (startup && user == null && supabaseService?.currentUser != null)) {
      _clearAccount();
      if (user != null) {
        _owner = user.id;
        guest = false;
        page = 'home';
        name = (user.userMetadata?['full_name'] as String?) ??
            user.email?.split('@').first ?? 'User';
      }
    }
    _expiryTimer?.cancel();
    final expiry = supabaseService?.sessionExpiry;
    if (user != null && expiry != null) {
      _expiryTimer = Timer(expiry.difference(DateTime.now()), () => _syncAccount());
    }
    if (changed && !startup) {
      notifyListeners();
      if (user != null) unawaited(loadSaved());
    }
  }

  // Check the SDK as well as the epoch in case its stream event is still queued.
  bool _current(int epoch) {
    if (_disposed || epoch != _epoch || signingOut) return false;
    if (_activeUser?.id != _owner) {
      _syncAccount();
      return false;
    }
    return true;
  }

  bool _sessionRejected(Object? failure) {
    if (_owner == null) return false;
    if ((failure is AnalysisFailureException && failure.unauthorized) ||
        (failure is AuthException && failure.statusCode == '401') ||
        (failure is PostgrestException &&
            const {'PGRST301', 'PGRST303'}.contains(failure.code))) {
      unawaited(logout());
      return true;
    }
    return false;
  }

  @override
  void dispose() {
    _disposed = true;
    _authSubscription?.cancel();
    _clearAccount();
    super.dispose();
  }
  final SupabaseService? supabaseService;
  final AnalysisService _analysisService;
  final AnalysisSession _analysis;
  final bool _usesDemoService;
  AnalysisReport get report => _analysis.report;
  AnalysisStatus get status => _analysis.status;
  final _snapshots = <String, AnalysisReport>{};
  final savedDates = <String, DateTime>{};
  bool loadingSaved = false;
  bool savingReport = false;
  final List<DemoApplication> _applications = [];
  bool loadingApplications = false;
  int get applicationCount => _applications.length;
  String? _openedSavedKey;
  Future<void> loadSaved() async {
    final service = supabaseService;
    final epoch = _epoch;
    if (service == null || guest || loadingSaved || !_current(epoch)) return;
    loadingSaved = true;
    error = null;
    historyError = null;
    notifyListeners();
    try {
      final rows = await service.savedReports();
      if (!_current(epoch)) return;
      _snapshots.clear();
      savedDates.clear();
      for (final (report, date) in rows) {
        final key = report.id!;
        _snapshots[key] = report;
        savedDates[key] = date;
      }
      error = null;
      notifyListeners();
    } catch (failure) {
      if (!_current(epoch) || _sessionRejected(failure)) return;
      error = 'history';
      historyError = failure.toString();
    } finally {
      if (_current(epoch)) {
        loadingSaved = false;
        notifyListeners();
      }
    }
  }

  bool arabic = false, guest = true;
  bool _guestAccess = false;
  Iterable<DemoApplication> get sampleApplications =>
      demoApplications.where((app) => reportExamples.containsKey(app.name));
  String page = 'splash',
      query = '',
      historyQuery = '',
      category = '',
      historyFilter = '';
  String policy = 'privacy', source = 'automatic', input = '', name = '';
  String? error;
  String? historyError;
  AnalysisFailureException? _analysisFailure;
  String? get analysisError => arabic
      ? _analysisFailure?.messageAr ?? _analysisFailure?.message
      : _analysisFailure?.message;
  DemoApplication selected = demoApplications.first;
  int tab = 0, concern = 0;
  final List<(String, int)> _stack = [];

  Future<void> preloadStartupData() async {
    final service = _analysisService;
    final tasks = <Future<void>>[];
    if (service is SupabaseAnalysisService) {
      tasks.addAll([service.preloadPolicies(), loadApplications()]);
    }
    if (!guest && supabaseService != null) tasks.add(loadSaved());
    await Future.wait(tasks);
  }
  Future<void> loadApplications() async {
    final service = supabaseService;
    if (service == null) return;
    loadingApplications = true;
    notifyListeners();
    try {
      final rows = await service.readApplications();
      if (_disposed) return;
      _applications
        ..clear()
        ..addAll(rows.map((row) => DemoApplication(
          row['name_en'] as String,
          row['category_en'] as String? ?? 'Other',
          row['name_ar'] as String? ?? row['name_en'] as String,
          row['category_ar'] as String? ?? 'أخرى',
        )));
      if (_applications.isNotEmpty && !_applications.any((app) => app.name == selected.name)) {
        selected = _applications.first;
      }
    } catch (_) {
      error = 'catalog';
    } finally {
      loadingApplications = false;
      if (!_disposed) notifyListeners();
    }
  }
  List<String> get saved => _snapshots.keys.toList(growable: false);
  AnalysisReport savedReport(String id) => _snapshots[id]!;
  bool get showNavigation => ![
    'splash',
    'onboarding',
    'welcome',
    'login',
    'signup',
    'forgot',
    'reset',
    'guestPrompt',
  ].contains(page);
  void go(String next, {bool replace = false}) {
    if (signingOut) return;
    if (!replace && page != next) _stack.add((page, tab));
    page = next;
    error = null;
    notifyListeners();
  }

  void back() {
    if (!_current(_epoch)) return;
    if (_stack.isNotEmpty) {
      final (previousPage, previousTab) = _stack.removeLast();
      page = previousPage;
      tab = previousTab;
    } else if (!showNavigation ||
        (!_guestAccess && supabaseService?.currentUser == null)) {
      return;
    } else {
      page = 'home';
      tab = 0;
    }
    error = null;
    notifyListeners();
  }

  void selectTab(int index) {
    if (!_current(_epoch)) return;
    if (index == 2 && !guest) loadSaved();
    if (index == 2 && guest) {
      go('guestPrompt');
      return;
    }
    if (index == 3 && guest) {
      go('profile');
      tab = 3;
    } else {
      tab = index;
      page = ['home', 'explore', 'history', 'profile'][index];
      _stack.clear();
      error = null;
    }
    notifyListeners();
  }

  void language(bool value) {
    arabic = value;
    notifyListeners();
  }

  void enter(bool asGuest) {
    if (supabaseService != null && (!asGuest || _activeUser != null)) {
      _syncAccount();
      return;
    }
    _clearAccount();
    _guestAccess = asGuest;
    guest = asGuest;
    tab = 0;
    page = 'home';
    _stack.clear();
    notifyListeners();
    if (!asGuest) loadSaved();
  }

  void selectApp(DemoApplication app) {
    selected = app;
    go('details');
  }

  void selectPolicy(String value) {
    policy = value;
    source = 'automatic';
    input = '';
    go('source');
  }

  List<(String, String)> get categories {
    final seen = <String>{};
    return [
      (
        'Finance and banking',
        arabic ? 'المالية والبنوك' : 'Finance and banking',
      ),
      for (final app in _applications)
        if (seen.add(app.category)) (app.category, app.subtitle(arabic)),
    ];
  }

  bool isFinanceCategory(String value) => [
    'bank',
    'payment',
    'fintech',
    'investing',
    'wallet',
  ].any((term) => value.toLowerCase().contains(term));

  void enterCustomPolicy() {
    final label = query.trim();
    selected = DemoApplication(
      label.isEmpty ? 'Custom application' : label,
      'Other',
      label.isEmpty ? 'تطبيق مخصص' : label,
      'أخرى',
    );
    policy = 'privacy';
    source = 'automatic';
    input = '';
    go('source');
  }

  void updateQuery(String value) {
    query = value;
    notifyListeners();
  }

  void selectCategory(String value) {
    category = category == value ? '' : value;
    notifyListeners();
  }

  List<DemoApplication> get results => _applications.where((app) {
    final q = query.trim().toLowerCase();
    return (q.isEmpty ||
            app.name.toLowerCase().contains(q) ||
            app.arName.toLowerCase().contains(q) ||
            app.category.toLowerCase().contains(q) ||
            app.arCategory.contains(q)) &&
        (category.isEmpty ||
            app.category == category ||
            (category == 'Finance and banking' &&
                isFinanceCategory(app.category)));
  }).toList();
  void setSource(String value) {
    source = value;
    input = '';
    error = null;
    notifyListeners();
  }

  void setInput(String value) {
    input = value;
  }

  void preview() {
    final epoch = _epoch;
    if (!_current(epoch)) return;
    _analysisFailure = null;
    final request = AnalysisRequest(
      application: selected.name,
      policy: PolicyType.values.byName(policy),
      source: PolicySource.values.byName(source),
      input: input,
    );
    if (!request.isValid) {
      error = source;
      notifyListeners();
      return;
    }
    if (_usesDemoService) {
      error = 'analysis';
      notifyListeners();
      return;
    }
    go('loading');
    _analysis.start(request).then((_) {
      if (_current(epoch) && page == 'loading') advance();
    }).onError((failure, stack) {
      if (!_current(epoch) || _sessionRejected(failure) || page != 'loading') {
        return;
      }
      page = 'source';
      if (failure is MissingPolicyTextException) {
        source = 'text';
        input = '';
        error = 'text';
      } else {
        error = 'analysis';
        _analysisFailure = failure is AnalysisFailureException
            ? failure
            : null;
      }
      notifyListeners();
    });
  }

  void advance() {
    if (page != 'loading' || !_current(_epoch)) return;
    switch (_analysis.advance()) {
      case AnalysisStatus.complete:
        go('report', replace: true);
      case AnalysisStatus.failed:
        back();
        error = 'analysis';
        notifyListeners();
      default:
        notifyListeners();
    }
  }

  void openSample(DemoApplication app) {
    selected = app;
    if (!reportExamples.containsKey(app.name)) {
      selectPolicy('privacy');
      error = 'unavailable';
      notifyListeners();
      return;
    }
    policy = 'privacy';
    _analysis.show(
      const MockAnalysisService().sample(app.name, PolicyType.privacy),
    );
    go('report');
  }

  bool get isSaved => _snapshots.containsKey(report.id);
  Future<void> save() async {
    final epoch = _epoch;
    if (!_current(epoch)) return;
    if (guest) {
      go('guestPrompt');
      return;
    }
    if (isSaved) return;
    if (savingReport) return;
    final current = report;
    final key = current.id;
    savingReport = true;
    error = null;
    notifyListeners();
    try {
      if (key == null || supabaseService == null) {
        error = 'save';
        notifyListeners();
        return;
      }
      await supabaseService!.saveReport(key);
      if (!_current(epoch)) return;
      _snapshots[key] = current;
      savedDates[key] = DateTime.now();
      error = null;
    } catch (failure) {
      if (!_current(epoch) || _sessionRejected(failure)) return;
      error = 'save';
    } finally {
      if (_current(epoch)) {
        savingReport = false;
        notifyListeners();
      }
    }
  }

  void openSaved(String key) {
    if (guest || !_current(_epoch)) return;
    _openedSavedKey = key;
    final snapshot = _snapshots[key];
    if (snapshot == null) return;
    selected =
        demoApplications
            .where((app) => app.name == snapshot.application)
            .firstOrNull ??
        DemoApplication(
          snapshot.application,
          'Other',
          snapshot.application,
          'أخرى',
        );
    policy = snapshot.policy.name;
    _analysis.show(snapshot);
    go('saved');
  }

  Future<void> removeSaved() async {
    final epoch = _epoch;
    if (guest || !_current(epoch)) return;
    final key = _openedSavedKey ?? report.id;
    final id = _snapshots[key]?.id;
    try {
      if (id != null && supabaseService != null) {
        await supabaseService!.removeReport(id);
        if (!_current(epoch)) return;
      }
      _snapshots.remove(key);
      savedDates.remove(key);
      _openedSavedKey = null;
      back();
    } catch (failure) {
      if (!_current(epoch) || _sessionRejected(failure)) return;
      error = 'save';
      notifyListeners();
    }
  }

  void openConcern(int index) {
    concern = index;
    go('concern');
  }

  void updateHistory(String value) {
    historyQuery = value;
    notifyListeners();
  }

  void filterHistory(String value) {
    historyFilter = value;
    notifyListeners();
  }

  Future<void> logout() async {
    if (signingOut || _disposed) return;
    final service = supabaseService;
    final owner = _owner;
    final accountName = name;
    if (service == null || owner == null || _activeUser?.id != owner) {
      _clearAccount();
      if (service != null) _syncAccount();
      notifyListeners();
      return;
    }
    _clearAccount();
    final epoch = _epoch;
    _owner = owner;
    guest = false;
    signingOut = true;
    page = 'profile';
    tab = 3;
    notifyListeners();
    try {
      await service.signOut();
    } catch (_) {
      // Supabase may have cleared its local session before a remote error.
    }
    if (_disposed || epoch != _epoch) return;
    signingOut = false;
    _syncAccount();
    if (_owner == owner) {
      name = accountName;
      error = 'logout';
      notifyListeners();
    }
  }

  void invalid() {
    error = 'form';
    notifyListeners();
  }
}

class LensScope extends InheritedNotifier<LensViewModel> {
  const LensScope({
    super.key,
    required LensViewModel model,
    required super.child,
  }) : super(notifier: model);
  static LensViewModel of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LensScope>()!.notifier!;
}
