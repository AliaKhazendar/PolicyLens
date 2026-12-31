import 'screen_support.dart';

class AnalysisReportScreen extends StatelessWidget {
  const AnalysisReportScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final m = LensScope.of(context);
    String l(String en, String ar) => context.l(en, ar);
    final report = m.report;
    return LensPage(
      children: [
        if (report.isDemo) ...[
          SourceStatusBadge(label: demoNotice(context)),
          gap,
        ],
        if (m.page == 'saved') ...[
          LensPanel(
            color: LensColors.pale,
            child: Text(
              l(
                'Saved snapshot · may not reflect the latest policy.',
                'نسخة محفوظة · قد لا تعكس أحدث سياسة.',
              ),
            ),
          ),
          gap,
        ],
        ReportHeader(
          appName: m.selected.title(m.arabic),
          iconName: report.application,
          policy: policyLabel(context, report.policy.name),
          sourceStatus: sourceStatusLabel(context, report),
          actionLabel: m.page == 'saved'
              ? l('Remove save', 'إزالة الحفظ')
              : m.savingReport
              ? l('Saving…', 'جارٍ الحفظ…')
              : m.isSaved
              ? l('Saved', 'تم الحفظ')
              : l('Save Report', 'حفظ التقرير'),
          saved: m.isSaved || m.page == 'saved',
          onAction: m.page == 'saved' ? m.removeSaved : m.save,
        ),
        if (m.error == 'save') ...[
          gap,
          Text(l('Could not save this report. Please try again.', 'تعذر حفظ التقرير. حاول مرة أخرى.')),
        ],
        largeGap,
        if (report.status == 'partial') ...[
          for (final issue in report.issues)
            Text(issue.message.resolve(m.arabic)),
          gap,
        ],
        QuickSummaryCard(
          lines: [for (final line in report.summary) line.resolve(m.arabic)],
        ),
        largeGap,
        for (final section in report.sections)
          ExpandableSection(
            title: section.title.resolve(m.arabic),
            icon: Icons.description_outlined,
            child: Text(section.body.resolve(m.arabic)),
          ),
        largeGap,
        SectionHeader(
          title: report.policy.name == 'both'
              ? l('Key Policy Findings', 'أهم نتائج السياسات')
              : l('Important Privacy Concerns', 'مخاوف الخصوصية المهمة'),
        ),
        smallGap,
        Text(
          l(
            'Priorities help you review clauses and do not determine whether an app is safe.',
            'تساعد الأولويات في مراجعة البنود ولا تحدد سلامة التطبيق.',
          ),
        ),
        gap,
        for (final (i, concern) in report.concerns.indexed) ...[
          PrivacyConcernCard(
            title: concern.title.resolve(m.arabic),
            level: concern.priority,
            onTap: () => m.openConcern(i),
          ),
          smallGap,
        ],
        gap,
        HelpMeDecideCard(
          message: report.guidance.message.resolve(m.arabic),
          onReview: report.concerns.isEmpty ? m.back : () => m.openConcern(0),
          onContinue: m.back,
          onExit: () => m.selectTab(1),
        ),
        gap,
        SettingsTile(
          icon: Icons.verified_outlined,
          title: l('Source Verification', 'التحقق من المصدر'),
          subtitle: sourceStatusLabel(context, report),
          onTap: () => m.go('verify'),
        ),
      ],
    );
  }
}
