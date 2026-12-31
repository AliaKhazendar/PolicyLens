import 'screen_support.dart';

class SourceVerificationScreen extends StatelessWidget {
  const SourceVerificationScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final m = LensScope.of(context);
    String l(String en, String ar) => context.l(en, ar);
    return LensPage(
      children: [
        if (m.report.isDemo) ...[
          SourceStatusBadge(label: demoNotice(context)),
          gap,
        ],
        ScreenHeader(
          title: l('Source Verification', 'التحقق من المصدر'),
          subtitle: l(
            'See which document the report uses and what has not been verified.',
            'اطلع على المستند المستخدم وما لم يتم التحقق منه.',
          ),
        ),
        gap,
        LensPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                m.selected.title(m.arabic),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              smallGap,
              Text(policyLabel(context, m.report.policy.name)),
              gap,
              SourceStatusBadge(
                label: m.report.isDemo
                    ? l(
                        'Illustrative sample · not verified',
                        'نموذج توضيحي · غير متحقق منه',
                      )
                    : m.report.document.verified
                    ? l('Verified source', 'مصدر متحقق منه')
                    : l('Source not verified', 'المصدر غير متحقق منه'),
              ),
              gap,
              if (m.report.document.url != null) Text(m.report.document.url!),
              if (m.report.document.version != null)
                Text(m.report.document.version!),
              if (m.report.document.publishedAt != null)
                Text(m.report.document.publishedAt!.toIso8601String()),
              if (m.report.document.retrievedAt != null)
                Text(m.report.document.retrievedAt!.toIso8601String()),
              if (m.report.isDemo)
                Text(
                  l(
                    'Illustrative wording is not an official quotation.',
                    'النص التوضيحي ليس اقتباساً رسمياً.',
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
