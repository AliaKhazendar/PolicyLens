import '../view_models/report_examples.dart';
import 'screen_support.dart';

class AnalysisReportScreen extends StatelessWidget {
  const AnalysisReportScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final m = LensScope.of(context);
    String l(String en, String ar) => context.l(en, ar);
    final example = reportExamples[m.selected.name]!;
    return LensPage(
      children: [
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
          iconName: m.selected.name,
          policy: policyLabel(context, m.policy),
          actionLabel: m.page == 'saved'
              ? l('Remove save', 'إزالة الحفظ')
              : m.isSaved
              ? l('Saved', 'تم الحفظ')
              : l('Save Report', 'حفظ التقرير'),
          onAction: m.page == 'saved' ? m.removeSaved : m.save,
        ),
        largeGap,
        QuickSummaryCard(
          lines: [
            l(example.$1, example.$2),
            if (m.policy == 'privacy')
              l(
                'Activity may influence personalized content and ads.',
                'قد يؤثر النشاط على المحتوى والإعلانات المخصصة.',
              )
            else
              l(
                'The example terms describe account use and service limitations.',
                'تصف الشروط النموذجية استخدام الحساب وحدود الخدمة.',
              ),
            l(
              'Some records may be retained after deletion.',
              'قد يتم الاحتفاظ ببعض السجلات بعد الحذف.',
            ),
          ],
        ),
        largeGap,
        for (final section in [
          (
            l('Data Collection', 'جمع البيانات'),
            l(
              'Account details, device information and activity are examples in this preview.',
              'تفاصيل الحساب ومعلومات الجهاز والنشاط أمثلة في هذه المعاينة.',
            ),
          ),
          (
            l('Data Usage', 'استخدام البيانات'),
            l(
              'The example describes using activity to personalize features.',
              'يصف المثال استخدام النشاط لتخصيص الميزات.',
            ),
          ),
          (
            l('Data Sharing', 'مشاركة البيانات'),
            l(
              'Review the sample discussion of service providers and partners.',
              'راجع المثال المتعلق بمقدمي الخدمات والشركاء.',
            ),
          ),
        ])
          ExpandableSection(
            title: section.$1,
            icon: Icons.description_outlined,
            child: Text(section.$2),
          ),
        largeGap,
        SectionHeader(
          title: l('Important Privacy Concerns', 'مخاوف الخصوصية المهمة'),
        ),
        smallGap,
        Text(
          l(
            'Priorities help you review clauses and do not determine whether an app is safe.',
            'تساعد الأولويات في مراجعة البنود ولا تحدد سلامة التطبيق.',
          ),
        ),
        gap,
        for (var i = 0; i < 3; i++) ...[
          PrivacyConcernCard(
            title: concernTitle(context, i),
            level: [1, 2, 0][i],
            onTap: () => m.openConcern(i),
          ),
          smallGap,
        ],
        gap,
        HelpMeDecideCard(
          onReview: () => m.openConcern(0),
          onContinue: m.back,
          onExit: () => m.selectTab(1),
        ),
        gap,
        SettingsTile(
          icon: Icons.verified_outlined,
          title: l('Source Verification', 'التحقق من المصدر'),
          subtitle: l(
            'Illustrative sample · not verified',
            'نموذج توضيحي · غير متحقق منه',
          ),
          onTap: () => m.go('verify'),
        ),
      ],
    );
  }
}
