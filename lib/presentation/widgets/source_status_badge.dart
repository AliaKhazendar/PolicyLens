import '../../core/theme/design.dart';

class SourceStatusBadge extends StatelessWidget {
  const SourceStatusBadge({super.key, required this.label});
  final String label;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: LensColors.pale,
      borderRadius: BorderRadius.circular(30),
    ),
    child: Text(
      label,
      style: const TextStyle(
        color: LensColors.navy,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}
