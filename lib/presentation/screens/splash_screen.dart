import 'screen_support.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final m = LensScope.of(context);
    String l(String en, String ar) => context.l(en, ar);
    return LensPage(
      back: false,
      children: [
        const SizedBox(height: 110),
        const Center(child: PolicyLensLogo(size: 78)),
        largeGap,
        const Center(child: PolicyLensBrand()),
        largeGap,
        Center(child: Text(l('Opening PolicyLens', 'جارٍ فتح بوليسي لينز'))),
        gap,
        const Center(
          child: SizedBox.square(
            dimension: 24,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
        largeGap,
        PrimaryButton(
          label: l('Get Started', 'ابدأ الآن'),
          onPressed: () => m.go('onboarding'),
        ),
      ],
    );
  }
}
