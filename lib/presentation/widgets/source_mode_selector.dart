import '../../core/theme/design.dart';
import 'category_chip.dart';

class SourceModeSelector extends StatelessWidget {
  const SourceModeSelector({
    super.key,
    required this.index,
    required this.onSelected,
  });
  final int index;
  final ValueChanged<int> onSelected;
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final entry in [
        context.l('Sample', 'نموذج'),
        context.l('Policy URL', 'رابط السياسة'),
        context.l('Paste text', 'لصق النص'),
      ].indexed)
        CategoryChip(
          label: entry.$2,
          selected: index == entry.$1,
          onTap: () => onSelected(entry.$1),
        ),
    ],
  );
}
