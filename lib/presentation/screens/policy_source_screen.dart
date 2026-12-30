import 'screen_support.dart';

class PolicySourceScreen extends StatelessWidget {
  const PolicySourceScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final m = LensScope.of(context);
    String l(String en, String ar) => context.l(en, ar);
    return LensPage(
      children: [
        ScreenHeader(
          title: l('Choose a policy source', 'اختر مصدر السياسة'),
          subtitle: l(
            'Use a ready-made sample or provide your own source.',
            'استخدم نموذجاً جاهزاً أو قدم مصدرك الخاص.',
          ),
        ),
        gap,
        LensPanel(
          child: Row(
            children: [
              ApplicationIcon(name: m.selected.name),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      m.selected.title(m.arabic),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(policyLabel(context, m.policy)),
                  ],
                ),
              ),
            ],
          ),
        ),
        largeGap,
        SourceModeSelector(
          index: ['sample', 'url', 'text'].indexOf(m.source),
          onSelected: (i) => m.setSource(['sample', 'url', 'text'][i]),
        ),
        if (m.source != 'sample') ...[
          gap,
          LensTextField(
            key: ValueKey(m.source),
            label: m.source == 'url'
                ? l('Policy address', 'عنوان السياسة')
                : l('Policy text', 'نص السياسة'),
            maxLines: m.source == 'text' ? 6 : 1,
            onChanged: m.setInput,
            error: m.error != m.source
                ? null
                : l('Enter a valid value.', 'أدخل قيمة صحيحة.'),
          ),
        ],
        gap,
        LensPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l('Source information', 'معلومات المصدر'),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              smallGap,
              SourceStatusBadge(label: l('Not verified', 'غير متحقق منه')),
              smallGap,
              Text(
                l(
                  'This preview uses local demo content. Links are not retrieved and sample wording is illustrative.',
                  'تستخدم المعاينة محتوى تجريبياً محلياً. لا يتم جلب الروابط والنصوص النموذجية توضيحية.',
                ),
              ),
            ],
          ),
        ),
        largeGap,
        if (m.error == 'unavailable')
          Text(
            l(
              'No demo report is available for this application.',
              'لا يتوفر تقرير تجريبي لهذا التطبيق.',
            ),
          ),
        if (m.error == 'analysis')
          Text(
            l(
              'Could not prepare the preview. Try again.',
              'تعذر تحضير المعاينة. حاول مرة أخرى.',
            ),
          ),
        PrimaryButton(
          label: l('Preview analysis', 'معاينة التحليل'),
          onPressed: m.preview,
        ),
      ],
    );
  }
}
