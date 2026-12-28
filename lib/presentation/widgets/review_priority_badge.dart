import '../../core/theme/design.dart';

class ReviewPriorityBadge extends StatelessWidget {
  const ReviewPriorityBadge({super.key, required this.level});
  final int level;
  @override
  Widget build(BuildContext context) {
    final color = level == 2
        ? LensColors.red
        : level == 1
        ? LensColors.amber
        : LensColors.green;
    final label = level == 2
        ? context.l('High', 'مرتفع')
        : level == 1
        ? context.l('Medium', 'متوسط')
        : context.l('Low', 'منخفض');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    );
  }
}
