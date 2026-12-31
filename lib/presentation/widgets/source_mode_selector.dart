import 'package:flutter/widgets.dart';

/// Source selection is automatic. The analysis service uses the saved policy URL
/// and only asks for pasted text when the catalog has no usable URL.
class SourceModeSelector extends StatelessWidget {
  const SourceModeSelector({super.key, required this.index, required this.onSelected});
  final int index;
  final ValueChanged<int> onSelected;
  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
