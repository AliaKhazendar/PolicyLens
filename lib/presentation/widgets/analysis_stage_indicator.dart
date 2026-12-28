import '../../core/theme/design.dart';

class AnalysisStageIndicator extends StatelessWidget {
  const AnalysisStageIndicator({super.key, required this.stage});
  final int stage;
  @override
  Widget build(BuildContext context) {
    final labels = [
      context.l('Preparing source preview', 'تحضير معاينة المصدر'),
      context.l('Reviewing sample sections', 'مراجعة الأقسام النموذجية'),
      context.l('Opening the report', 'فتح التقرير'),
    ];
    return Column(
      children: [
        for (final item in labels.indexed)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              item.$1 < stage
                  ? Icons.check_circle
                  : Icons.radio_button_unchecked,
              color: item.$1 <= stage ? LensColors.blue : LensColors.muted,
            ),
            title: Text(item.$2),
          ),
      ],
    );
  }
}
