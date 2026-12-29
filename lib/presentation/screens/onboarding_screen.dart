import 'screen_support.dart';

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final m = LensScope.of(context);
    String l(String en, String ar) => context.l(en, ar);
    return LensPage(
      back: false,
      children: [
        const SizedBox(height: 36),
        LensPanel(
          color: LensColors.pale,
          padding: const EdgeInsets.symmetric(vertical: 48),
          child: const Icon(
            Icons.manage_search,
            size: 88,
            color: LensColors.blue,
          ),
        ),
        largeGap,
        Text(
          l('Understand what you agree to.', 'افهم ما توافق عليه.'),
          style: Theme.of(context).textTheme.headlineLarge,
        ),
        gap,
        Text(
          l(
            'See what apps collect, why they use it, and which clauses matter without getting lost in legal language.',
            'اكتشف ما تجمعه التطبيقات ولماذا تستخدمه وأهم البنود بلغة واضحة.',
          ),
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        const SizedBox(height: 32),
        PrimaryButton(
          label: l('Get Started', 'ابدأ الآن'),
          onPressed: () => m.go('welcome'),
        ),
        TextButton(
          onPressed: () => m.go('welcome'),
          child: Text(l('Skip', 'تخطي')),
        ),
      ],
    );
  }
}
