import 'screen_support.dart';

class ConcernClauseDetailsScreen extends StatelessWidget {
  const ConcernClauseDetailsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final m = LensScope.of(context);
    String l(String en, String ar) => context.l(en, ar);
    final concern = m.report.concerns[m.concern];
    return LensPage(
      children: [
        if (m.report.isDemo) ...[
          SourceStatusBadge(label: demoNotice(context)),
          gap,
        ],
        ScreenHeader(
          title: concern.title.resolve(m.arabic),
          subtitle:
              '${m.selected.title(m.arabic)} · ${policyLabel(context, m.policy)}',
        ),
        gap,
        ReviewPriorityBadge(level: concern.priority),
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
              Text(concern.explanation.resolve(m.arabic)),
              gap,
              Text(
                l('Everyday example', 'مثال يومي'),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              smallGap,
              Text(concern.example.resolve(m.arabic)),
            ],
          ),
        ),
        gap,
        ExpandableSection(
          title: l(
            'Why it matters and possible impact',
            'الأهمية والتأثير المحتمل',
          ),
          child: Text(concern.explanation.resolve(m.arabic)),
        ),
        ExpandableSection(
          title: l('Practical precautions', 'احتياطات عملية'),
          child: Text(concern.precaution.resolve(m.arabic)),
        ),
        ExpandableSection(
          title: l('Relevant wording and source', 'النص ذي الصلة والمصدر'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (concern.evidence.originalExcerpt.isNotEmpty)
                Text(concern.evidence.originalExcerpt),
              if (concern.evidence.sourceLocation.isNotEmpty)
                Text(concern.evidence.sourceLocation),
              Text(concern.evidence.wording.resolve(m.arabic)),
            ],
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
