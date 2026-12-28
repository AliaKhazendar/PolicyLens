import 'screen_support.dart';

class ConcernClauseDetailsScreen extends StatelessWidget {
  const ConcernClauseDetailsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final m = LensScope.of(context);
    String l(String en, String ar) => context.l(en, ar);
    final details = [
      (
        l('Activity may personalize advertising.', 'قد يخصص النشاط الإعلانات.'),
        l(
          'After watching bicycle videos, you may see ads for bike helmets.',
          'بعد مشاهدة فيديوهات الدراجات قد ترى إعلانات لخوذات الدراجات.',
        ),
        l('Review advertising preferences.', 'راجع تفضيلات الإعلانات.'),
      ),
      (
        l(
          'Activity on partner sites may be associated with an account.',
          'قد يرتبط النشاط على مواقع الشركاء بالحساب.',
        ),
        l(
          'A visit to a shopping site might inform suggestions in the app.',
          'قد تؤثر زيارة متجر على الاقتراحات داخل التطبيق.',
        ),
        l(
          'Review off-app activity and sharing controls.',
          'راجع إعدادات النشاط خارج التطبيق ومشاركة البيانات.',
        ),
      ),
      (
        l(
          'Some records may remain after deletion.',
          'قد تبقى بعض السجلات بعد الحذف.',
        ),
        l(
          'A dispute record might be kept after an account is removed.',
          'قد يحتفظ بسجل نزاع بعد إزالة الحساب.',
        ),
        l(
          'Check retention exceptions and available deletion options.',
          'تحقق من استثناءات الاحتفاظ وخيارات الحذف المتاحة.',
        ),
      ),
    ][m.concern];
    return LensPage(
      children: [
        ScreenHeader(
          title: concernTitle(context, m.concern),
          subtitle:
              '${m.selected.title(m.arabic)} · ${policyLabel(context, m.policy)}',
        ),
        gap,
        ReviewPriorityBadge(level: [1, 2, 0][m.concern]),
        largeGap,
        LensPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l('In plain language', 'بلغة بسيطة'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              smallGap,
              Text(details.$1),
              gap,
              Text(
                l('Everyday example', 'مثال يومي'),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              smallGap,
              Text(details.$2),
            ],
          ),
        ),
        gap,
        ExpandableSection(
          title: l(
            'Why it matters and possible impact',
            'الأهمية والتأثير المحتمل',
          ),
          child: Text(details.$1),
        ),
        ExpandableSection(
          title: l('Practical precautions', 'احتياطات عملية'),
          child: Text(details.$3),
        ),
        ExpandableSection(
          title: l('Relevant wording and source', 'النص ذي الصلة والمصدر'),
          child: Text(
            l(
              'Illustrative wording only. No official clause has been verified.',
              'نص توضيحي فقط. لم يتم التحقق من بند رسمي.',
            ),
          ),
        ),
        gap,
        SecondaryButton(
          label: l('Source Verification', 'التحقق من المصدر'),
          onPressed: () => m.go('verify'),
        ),
      ],
    );
  }
}
