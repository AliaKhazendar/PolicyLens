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
                label: l(
                  'Illustrative sample · not verified',
                  'نموذج توضيحي · غير متحقق منه',
                ),
              ),
              gap,
              Text(
                l(
                  'Policy version and publication date: not confirmed.',
                  'إصدار السياسة وتاريخ النشر: غير مؤكدين.',
                ),
              ),
              gap,
              Text(
                l(
                  'The demo does not fetch or verify sources. Illustrative wording is not an official quotation.',
                  'لا تجلب المعاينة المصادر أو تتحقق منها. النص التوضيحي ليس اقتباساً رسمياً.',
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
