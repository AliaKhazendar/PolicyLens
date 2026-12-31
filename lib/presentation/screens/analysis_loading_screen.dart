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
          l(
            m.status == AnalysisStatus.complete
                ? 'Analysis ready'
                : 'Analyzing policy',
            m.status == AnalysisStatus.complete
                ? 'التحليل جاهز'
                : 'جارٍ تحليل السياسة',
          ),
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        smallGap,
        Text(
          l(
            m.supabaseService == null
                ? 'Illustrative sample analysis.'
                : 'Retrieving and analyzing the selected policy.',
            m.supabaseService == null
                ? 'تحليل توضيحي تجريبي.'
                : 'جارٍ جلب السياسة المحددة وتحليلها.',
          ),
          textAlign: TextAlign.center,
        ),
        largeGap,
        AnalysisStageIndicator(stage: m.status.index),
      ],
    );
  }
}
