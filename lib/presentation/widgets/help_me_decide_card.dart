import '../../core/theme/design.dart';
import 'lens_panel.dart';

class HelpMeDecideCard extends StatelessWidget {
  const HelpMeDecideCard({
    super.key,
    required this.onReview,
    required this.onContinue,
    required this.onExit,
  });
  final VoidCallback onReview, onContinue, onExit;
  @override
  Widget build(BuildContext context) => LensPanel(
    color: LensColors.pale,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.l('Help Me Decide', 'ساعدني على الاختيار'),
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        Text(
          context.l(
            'Review the concerns and your privacy preferences before deciding. The choice is yours.',
            'راجع المخاوف وتفضيلات الخصوصية قبل اتخاذ قرارك. الخيار لك.',
          ),
        ),
        TextButton(
          onPressed: onReview,
          child: Text(
            context.l('Review more details', 'راجع المزيد من التفاصيل'),
          ),
        ),
        TextButton(
          onPressed: onContinue,
          child: Text(context.l('Continue on my own', 'المتابعة بمفردي')),
        ),
        TextButton(
          onPressed: onExit,
          child: Text(context.l('Back to Explore', 'العودة للاستكشاف')),
        ),
      ],
    ),
  );
}
