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
          title: l('Analyze policy documents', 'حلّل وثائق السياسة'),
          subtitle: l(
            'We will use all policy links saved for this app. If none exist, paste the policy text.',
            'سنستخدم كل روابط السياسات المحفوظة لهذا التطبيق. إذا لم يوجد أي رابط، الصق نص السياسة.',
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
        if (m.source == 'text') ...[
          gap,
          LensTextField(
            key: const ValueKey('fallback-policy-text'),
            label: l('Paste the privacy policy and terms because no saved links were found', 'الصق سياسة الخصوصية والشروط لعدم وجود روابط محفوظة'),
            maxLines: 7,
            onChanged: m.setInput,
            error: m.error == 'text' ? l('Paste the policy text.', 'الصق نص السياسة.') : null,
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
              Text(
                m.supabaseService == null
                    ? l(
                        'Analysis is unavailable right now. Please try again later.',
                        'التحليل غير متاح حالياً. حاول مرة أخرى لاحقاً.',
                      )
                    : l(
                        'We will analyze the selected policy and show you the results here.',
                        'سنحلّل السياسة المحددة ونعرض لك النتائج هنا.',
                      ),
              ),
            ],
          ),
        ),
        largeGap,
        if (m.error == 'analysis')
          Text(
            m.analysisError ?? l(
              'Analysis failed. Check the connection and try again.',
              'تعذر التحليل. تحقق من الاتصال وحاول مجدداً.',
            ),
          ),
        PrimaryButton(
          label: m.policy == 'both'
              ? l('Analyze both documents', 'حلّل الوثيقتين معاً')
              : l('Analyze policy', 'حلّل السياسة'),
          onPressed: m.preview,
        ),
      ],
    );
  }
}
