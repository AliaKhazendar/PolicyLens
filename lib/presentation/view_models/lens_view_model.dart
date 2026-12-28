import '../../core/theme/design.dart';

class DemoApplication {
  const DemoApplication(this.name, this.category, this.arName, this.arCategory);
  final String name, category, arName, arCategory;
  String title(bool ar) => ar ? arName : name;
  String subtitle(bool ar) => ar ? arCategory : category;
}

const demoApplications = [
  DemoApplication('Facebook', 'Social Media', 'فيسبوك', 'التواصل الاجتماعي'),
  DemoApplication('Instagram', 'Social Media', 'إنستغرام', 'التواصل الاجتماعي'),
  DemoApplication('WhatsApp', 'Communication', 'واتساب', 'التواصل'),
  DemoApplication('YouTube', 'Entertainment', 'يوتيوب', 'الترفيه'),
  DemoApplication('TikTok', 'Entertainment', 'تيك توك', 'الترفيه'),
  DemoApplication('Google', 'Productivity', 'جوجل', 'الإنتاجية'),
  DemoApplication('Netflix', 'Entertainment', 'نتفليكس', 'الترفيه'),
];

class LensViewModel extends ChangeNotifier {
  bool arabic = false, guest = true;
  String page = 'splash',
      query = '',
      historyQuery = '',
      category = '',
      historyFilter = '';
  String policy = 'privacy', source = 'sample', input = '', name = 'Samira';
  String? error;
  DemoApplication selected = demoApplications.first;
  int tab = 0, concern = 0, stage = 0;
  final List<(String, int)> _stack = [];
  final List<String> saved = [];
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
    if (!replace && page != next) _stack.add((page, tab));
    page = next;
    error = null;
    notifyListeners();
  }

  void back() {
    if (_stack.isNotEmpty) {
      final (previousPage, previousTab) = _stack.removeLast();
      page = previousPage;
      tab = previousTab;
    } else if (page == 'splash' || page == 'welcome') {
      return;
    } else {
      page = 'home';
      tab = 0;
    }
    error = null;
    notifyListeners();
  }

  void selectTab(int index) {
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
    guest = asGuest;
    tab = 0;
    page = 'home';
    _stack.clear();
    notifyListeners();
  }

  void selectApp(DemoApplication app) {
    selected = app;
    go('details');
  }

  void selectPolicy(String value) {
    policy = value;
    source = 'sample';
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

  List<DemoApplication> get results => demoApplications.where((app) {
    final q = query.trim().toLowerCase();
    return (q.isEmpty ||
            app.name.toLowerCase().contains(q) ||
            app.arName.contains(q)) &&
        (category.isEmpty || app.category == category);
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
    final uri = Uri.tryParse(input.trim());
    if (source == 'url' &&
        (uri == null ||
            !['http', 'https'].contains(uri.scheme) ||
            !uri.host.contains('.') ||
            uri.host.startsWith('.') ||
            uri.host.contains('..'))) {
      error = 'url';
      notifyListeners();
      return;
    }
    if (source == 'text' && input.trim().isEmpty) {
      error = 'text';
      notifyListeners();
      return;
    }
    stage = 0;
    go('loading');
  }

  void advance() {
    if (page != 'loading') return;
    if (stage >= 2) {
      go('report', replace: true);
    } else {
      stage++;
      notifyListeners();
    }
  }

  String get reportKey => '${selected.name}:$policy';
  bool get isSaved => saved.contains(reportKey);
  void save() {
    if (guest) {
      go('guestPrompt');
      return;
    }
    if (!isSaved) saved.add(reportKey);
    notifyListeners();
  }

  void openSaved(String key) {
    final parts = key.split(':');
    selected = demoApplications.firstWhere(
      (a) => a.name == parts.first,
      orElse: () => demoApplications.first,
    );
    policy = parts.length > 1 ? parts[1] : 'privacy';
    go('saved');
  }

  void removeSaved() {
    saved.remove(reportKey);
    back();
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

  void logout() {
    guest = true;
    page = 'welcome';
    tab = 0;
    saved.clear();
    _stack.clear();
    notifyListeners();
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
