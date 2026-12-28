import 'dart:async';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core/theme/design.dart';
import 'presentation/screens/screens.dart';
import 'presentation/view_models/lens_view_model.dart';
import 'presentation/widgets/widgets.dart';

void main() => runApp(const PolicyLensApp());

class PolicyLensApp extends StatefulWidget {
  const PolicyLensApp({super.key});
  @override
  State<PolicyLensApp> createState() => _PolicyLensAppState();
}

class _PolicyLensAppState extends State<PolicyLensApp> {
  final model = LensViewModel();
  Timer? timer;
  @override
  void initState() {
    super.initState();
    model.addListener(schedulePreview);
  }

  void schedulePreview() {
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
    model.removeListener(schedulePreview);
    model.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: model,
    builder: (context, _) => MaterialApp(
      title: 'PolicyLens',
      debugShowCheckedModeBanner: false,
      theme: lensTheme(),
      locale: Locale(model.arabic ? 'ar' : 'en'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: LensScope(model: model, child: const LensShell()),
    ),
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
        body: KeyedSubtree(key: ValueKey(m.page), child: screen),
        bottomNavigationBar: m.showNavigation
            ? PolicyLensBottomNavigation(index: m.tab, onSelected: m.selectTab)
            : null,
      ),
    );
  }
}
