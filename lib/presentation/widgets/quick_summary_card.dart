import '../../core/theme/design.dart';
import 'lens_panel.dart';

class QuickSummaryCard extends StatelessWidget {
  const QuickSummaryCard({super.key, required this.lines});
  final List<String> lines;
  @override
  Widget build(BuildContext context) => LensPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.l('Quick Summary', 'ملخص سريع'),
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        for (final line in lines)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text('•  $line'),
          ),
      ],
    ),
  );
}
