import 'screen_support.dart';

class AnalysisLoadingScreen extends StatelessWidget {
  const AnalysisLoadingScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final m = LensScope.of(context);
    String l(String en, String ar) => context.l(en, ar);
    return LensPage(
      children: [
        const SizedBox(height: 60),
        const Center(
          child: SizedBox.square(
            dimension: 50,
            child: CircularProgressIndicator(),
          ),
        ),
        largeGap,
        Text(
          l('Preparing your preview', 'جارٍ تحضير المعاينة'),
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        smallGap,
        Text(
          l(
            'Simulated analysis · no network request is running.',
            'تحليل تجريبي · لا يوجد طلب شبكة.',
          ),
          textAlign: TextAlign.center,
        ),
        largeGap,
        AnalysisStageIndicator(stage: m.status.index),
      ],
    );
  }
}
