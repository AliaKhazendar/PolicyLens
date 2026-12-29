import '../../core/theme/design.dart';
import 'lens_panel.dart';

class HelpMeDecideCard extends StatelessWidget {
  const HelpMeDecideCard({
    super.key,
    required this.message,
    required this.onReview,
    required this.onContinue,
    required this.onExit,
  });
  final String message;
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
        Text(message),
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
