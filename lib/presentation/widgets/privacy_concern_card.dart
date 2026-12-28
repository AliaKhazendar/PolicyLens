import '../../core/theme/design.dart';
import 'lens_panel.dart';
import 'review_priority_badge.dart';

class PrivacyConcernCard extends StatelessWidget {
  const PrivacyConcernCard({
    super.key,
    required this.title,
    required this.level,
    required this.onTap,
  });
  final String title;
  final int level;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => LensPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ReviewPriorityBadge(level: level),
        const SizedBox(height: 10),
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        TextButton.icon(
          onPressed: onTap,
          icon: const Icon(Icons.article_outlined, size: 18),
          label: Text(context.l('Review details', 'راجع التفاصيل')),
        ),
      ],
    ),
  );
}
