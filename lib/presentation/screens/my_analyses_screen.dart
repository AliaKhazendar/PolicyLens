import 'screen_support.dart';

class MyAnalysesScreen extends StatelessWidget {
  const MyAnalysesScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final m = LensScope.of(context);
    String l(String en, String ar) => context.l(en, ar);
    final filtered = m.saved
        .where(
          (key) =>
              key.toLowerCase().contains(m.historyQuery.toLowerCase()) &&
              (m.historyFilter.isEmpty || key.endsWith(m.historyFilter)),
        )
        .toList();
    return LensPage(
      back: false,
      children: [
        ScreenHeader(
          title: l('My Analyses', 'تحليلاتي'),
          subtitle: l(
            'Review reports saved in this demo session.',
            'راجع التقارير المحفوظة في هذه الجلسة.',
          ),
        ),
        gap,
        LensTextField(
          label: l('Search saved reports', 'ابحث في التقارير المحفوظة'),
          icon: Icons.search,
          onChanged: m.updateHistory,
        ),
        gap,
        Wrap(
          spacing: 8,
          children: [
            for (final item in [
              ('', l('All reports', 'كل التقارير')),
              ('privacy', policyLabel(context, 'privacy')),
              ('terms', policyLabel(context, 'terms')),
              ('both', policyLabel(context, 'both')),
            ])
              CategoryChip(
                label: item.$2,
                selected: m.historyFilter == item.$1,
                onTap: () => m.filterHistory(item.$1),
              ),
          ],
        ),
        largeGap,
        if (filtered.isEmpty)
          StateMessage(
            icon: Icons.bookmark_border,
            title: l('No saved analyses yet', 'لا توجد تحليلات محفوظة'),
            message: l(
              'Analyze a policy or open a sample report, then choose Save Report.',
              'حلل سياسة أو افتح تقريراً نموذجياً ثم اختر حفظ التقرير.',
            ),
            action: PrimaryButton(
              label: l('Analyze a Policy', 'تحليل سياسة'),
              onPressed: () => m.selectTab(1),
            ),
          ),
        for (final key in filtered) ...[
          ReportCard(
            name: key.split(':').first,
            kind: policyLabel(context, key.split(':').last),
            date: l('Saved demo', 'نموذج محفوظ'),
            onTap: () => m.openSaved(key),
          ),
          smallGap,
        ],
      ],
    );
  }
}
