import 'screen_support.dart';

class MyAnalysesScreen extends StatelessWidget {
  const MyAnalysesScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final m = LensScope.of(context);
    String l(String en, String ar) => context.l(en, ar);
    final filtered = m.saved
        .where(
          (key) {
            final report = m.savedReport(key);
            return '${report.application}:${report.policy.name}'
                .toLowerCase()
                .contains(m.historyQuery.toLowerCase());
          },
        )
        .toList();
    return LensPage(
      back: false,
      children: [
        ScreenHeader(
          title: l('My Analyses', 'تحليلاتي'),
          subtitle: l(
            m.guest
                ? 'Sign in to save and review your analyses across devices.'
                : 'Review analyses saved to your account.',
            m.guest
                ? 'سجّل الدخول لحفظ تحليلاتك ومراجعتها عبر أجهزتك.'
                : 'راجع التحليلات المحفوظة في حسابك.',
          ),
        ),
        gap,
        LensTextField(
          label: l('Search saved reports', 'ابحث في التقارير المحفوظة'),
          icon: Icons.search,
          onChanged: m.updateHistory,
        ),
        largeGap,
        if (m.loadingSaved)
          const Center(child: Padding(
            padding: EdgeInsets.all(24),
            child: CircularProgressIndicator(),
          )),
        if (!m.loadingSaved && m.error == 'history')
          Text(
            m.historyError == null
                ? l('Could not load saved analyses. Check your connection and try again.', 'تعذر تحميل التحليلات المحفوظة. تحقق من الاتصال وحاول مجددًا.')
                : l('Could not load saved analyses: ${m.historyError}', 'تعذر تحميل التحليلات المحفوظة: ${m.historyError}'),
          ),
        if (!m.loadingSaved && filtered.isEmpty)
          StateMessage(
            icon: Icons.bookmark_border,
            title: l('No saved analyses yet', 'لا توجد تحليلات محفوظة'),
            message: l(
              m.guest
                  ? 'Sign in to save analyses to your account.'
                  : 'Analyze a policy, then tap Save Report.',
              m.guest
                  ? 'سجّل الدخول لحفظ التحليلات في حسابك.'
                  : 'حلل سياسة ثم اضغط حفظ التقرير.',
            ),
            action: PrimaryButton(
              label: l('Analyze a Policy', 'تحليل سياسة'),
              onPressed: () => m.selectTab(1),
            ),
          ),
        for (final key in filtered) ...[
          ReportCard(
            name: m.savedReport(key).application,
            kind: policyLabel(context, m.savedReport(key).policy.name),
            date: m.savedDates[key]?.toLocal().toString().split('.').first ?? '',
            onTap: () => m.openSaved(key),
          ),
          smallGap,
        ],
      ],
    );
  }
}
