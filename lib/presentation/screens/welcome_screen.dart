import 'screen_support.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final m = LensScope.of(context);
    String l(String en, String ar) => context.l(en, ar);
    return LensPage(
      back: false,
      children: [
        const SizedBox(height: 50),
        const Center(child: PolicyLensLogo(size: 64)),
        largeGap,
        Text(
          l('Welcome to PolicyLens', 'مرحباً بك في بوليسي لينز'),
          style: Theme.of(context).textTheme.headlineLarge,
        ),
        gap,
        Text(
          l(
            'Privacy policies and terms, in plain language.',
            'سياسات الخصوصية والشروط بلغة بسيطة.',
          ),
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        const SizedBox(height: 36),
        PrimaryButton(
          label: l('Continue as Guest', 'المتابعة كضيف'),
          onPressed: () => m.enter(true),
        ),
        gap,
        SecondaryButton(
          label: l('Log In', 'تسجيل الدخول'),
          onPressed: () => m.go('login'),
        ),
        gap,
        SecondaryButton(
          label: l('Create Account', 'إنشاء حساب'),
          onPressed: () => m.go('signup'),
        ),
      ],
    );
  }
}
