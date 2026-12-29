import '../../core/theme/design.dart';

class CategoryChip extends StatelessWidget {
  const CategoryChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => ChoiceChip(
    label: Text(label),
    selected: selected,
    onSelected: (_) => onTap(),
    selectedColor: LensColors.pale,
    side: BorderSide(color: selected ? LensColors.blue : LensColors.line),
    labelStyle: TextStyle(
      color: selected ? LensColors.blue : LensColors.navy,
      fontWeight: FontWeight.w600,
    ),
  );
}
