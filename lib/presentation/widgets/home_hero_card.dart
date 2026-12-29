import '../../core/theme/design.dart';
import 'lens_panel.dart';
import 'primary_button.dart';

class HomeHeroCard extends StatelessWidget {
  const HomeHeroCard({super.key, required this.onAnalyze});
  final VoidCallback onAnalyze;
  @override
  Widget build(BuildContext context) => LensPanel(
    color: LensColors.pale,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Align(
          alignment: AlignmentDirectional.centerStart,
          child: Icon(Icons.manage_search, size: 36, color: LensColors.blue),
        ),
        const SizedBox(height: 8),
        Text(
          context.l('Understand what you agree to.', 'افهم ما توافق عليه.'),
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        Text(
          context.l(
            'Privacy policies and terms, in plain language.',
            'سياسات الخصوصية والشروط بلغة بسيطة.',
          ),
        ),
        const SizedBox(height: 16),
        PrimaryButton(
          label: context.l('Analyze a Policy', 'تحليل سياسة'),
          icon: Icons.arrow_forward,
          onPressed: onAnalyze,
        ),
      ],
    ),
  );
}
