import 'dart:async';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core/theme/design.dart';
import 'presentation/screens/screens.dart';
import 'presentation/view_models/lens_view_model.dart';
import 'presentation/widgets/widgets.dart';
import 'services/supabase_service.dart';
import 'analysis/supabase_analysis_service.dart';
import 'analysis/mock_analysis_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SupabaseService? service;
  try {
    service = await SupabaseService.initialize();
  } on FormatException {
    debugPrint('Supabase configuration invalid. Using demo mode.');
  } catch (_) {
    debugPrint('Supabase initialization failed. Using demo mode.');
  }
  runApp(PolicyLensApp(supabaseService: service));

  if (const bool.fromEnvironment('SUPABASE_SMOKE_TEST')) {
    if (service == null) {
      debugPrint('Catalog check skipped. Supabase is not configured.');
      return;
    }
    try {
      final found = await service.checkCatalog();
      debugPrint(
        found
            ? 'Catalog check passed. Application found.'
            : 'Catalog reachable. No applications visible.',
      );
    } catch (_) {
      debugPrint(
        'Catalog check failed. Check configuration, network and read access.',
      );
    }
  }
}

class PolicyLensApp extends StatefulWidget {
  const PolicyLensApp({super.key, this.supabaseService});

  final SupabaseService? supabaseService;
  @override
  State<PolicyLensApp> createState() => _PolicyLensAppState();
}

class _PolicyLensAppState extends State<PolicyLensApp> {
  late final LensViewModel model;
  Timer? timer;
  Timer? splashTimer;
  bool arabic = false;
  @override
  void initState() {
    super.initState();
    model = LensViewModel(
      supabaseService: widget.supabaseService,
      service: widget.supabaseService == null
          ? const MockAnalysisService()
          : SupabaseAnalysisService(widget.supabaseService!.client),
    );
    model.addListener(schedulePreview);
    unawaited(model.preloadStartupData().catchError((_) {}));
    splashTimer = Timer(const Duration(seconds: 2), () {
      if (mounted && model.page == 'splash') {
        model.go('onboarding', replace: true);
      }
    });
  }

  void schedulePreview() {
    if (arabic != model.arabic) {
      setState(() => arabic = model.arabic);
    }
    if (model.page != 'loading') {
      timer?.cancel();
      timer = null;
    } else if (timer == null || !timer!.isActive) {
      timer = Timer.periodic(
        const Duration(milliseconds: 650),
        (_) => model.advance(),
      );
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    splashTimer?.cancel();
    model.removeListener(schedulePreview);
    model.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'PolicyLens',
    debugShowCheckedModeBanner: false,
    theme: lensTheme(),
    locale: Locale(arabic ? 'ar' : 'en'),
    supportedLocales: const [Locale('en'), Locale('ar')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    home: LensScope(model: model, child: const LensShell()),
  );
}

class LensShell extends StatelessWidget {
  const LensShell({super.key});
  @override
  Widget build(BuildContext context) {
    final m = LensScope.of(context);
    final screen = switch (m.page) {
      'splash' => const SplashScreen(),
      'onboarding' => const OnboardingScreen(),
      'welcome' => const WelcomeScreen(),
      'login' => const LoginScreen(),
      'signup' => const CreateAccountScreen(),
      'forgot' => const ForgotPasswordScreen(),
      'reset' => const ResetConfirmationScreen(),
      'guestPrompt' => const GuestRegistrationPromptScreen(),
      'home' => const HomeScreen(),
      'explore' => const ExploreScreen(),
      'details' => const ApplicationDetailsScreen(),
      'source' => const PolicySourceScreen(),
      'loading' => const AnalysisLoadingScreen(),
      'report' => const AnalysisReportScreen(),
      'concern' => const ConcernClauseDetailsScreen(),
      'verify' => const SourceVerificationScreen(),
      'history' => const MyAnalysesScreen(),
      'saved' => const SavedReportDetailsScreen(),
      'profile' => const ProfileScreen(),
      'language' => const LanguageScreen(),
      'account' => const AccountSettingsScreen(),
      'credits' => const SubscriptionCreditsScreen(),
      _ => const HomeScreen(),
    };
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) m.back();
      },
      child: Scaffold(
        body: KeyedSubtree(key: ValueKey((m.accountEpoch, m.page)), child: screen),
        bottomNavigationBar: m.showNavigation
            ? PolicyLensBottomNavigation(index: m.tab, onSelected: m.selectTab)
            : null,
      ),
    );
  }
}
