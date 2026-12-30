import '../../core/theme/design.dart';

class ApplicationSearchField extends StatelessWidget {
  const ApplicationSearchField({
    super.key,
    required this.onChanged,
    this.controller,
    this.onTap,
    this.hint,
    this.onClear,
  });
  final ValueChanged<String> onChanged;
  final TextEditingController? controller;
  final VoidCallback? onTap;
  final String? hint;
  final VoidCallback? onClear;
  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    onChanged: onChanged,
    readOnly: onTap != null,
    onTap: onTap,
    textInputAction: TextInputAction.search,
    decoration: InputDecoration(
      hintText: hint ?? context.l('Search applications…', 'ابحث عن التطبيقات…'),
      prefixIcon: const Icon(Icons.search, color: LensColors.muted),
      suffixIcon: onClear != null && (controller?.text.isNotEmpty ?? false)
          ? IconButton(
              onPressed: onClear,
              tooltip: context.l('Clear search', 'مسح البحث'),
              icon: const Icon(Icons.clear),
            )
          : null,
    ),
  );
}
