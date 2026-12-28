import 'screen_support.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final m = LensScope.of(context);
    String l(String en, String ar) => context.l(en, ar);
    return LensPage(
      back: false,
      children: [
        Text(
          m.guest
              ? l('Welcome to PolicyLens', 'مرحباً بك في بوليسي لينز')
              : l('Hello, ', 'مرحباً، ') + m.name,
          style: Theme.of(context).textTheme.headlineLarge,
        ),
        smallGap,
        Text(
          l('YOUR PRIVACY TOOLKIT', 'أدوات الخصوصية الخاصة بك'),
          style: const TextStyle(
            color: LensColors.blue,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.1,
            fontSize: 12,
          ),
        ),
        largeGap,
        HomeHeroCard(onAnalyze: () => m.selectTab(1)),
        if (!m.guest) ...[
          smallGap,
          const Align(
            alignment: AlignmentDirectional.centerStart,
            child: CreditBalanceIndicator(credits: 5),
          ),
        ],
        gap,
        ApplicationSearchField(onChanged: (_) {}, onTap: () => m.selectTab(1)),
        largeGap,
        SectionHeader(
          title: l('Popular Applications', 'التطبيقات الشائعة'),
          action: l('Explore', 'استكشاف'),
          onTap: () => m.selectTab(1),
        ),
        smallGap,
        for (final app in demoApplications.take(4)) ...[
          ApplicationCard(
            name: app.title(m.arabic),
            category: app.subtitle(m.arabic),
            onTap: () => m.selectApp(app),
          ),
          smallGap,
        ],
        largeGap,
        SectionHeader(
          title: m.guest
              ? l('Sample Reports', 'تقارير نموذجية')
              : l('Recent Analyses', 'التحليلات الأخيرة'),
        ),
        smallGap,
        for (final app in [demoApplications[0], demoApplications[3]]) ...[
          ReportCard(
            name: app.title(m.arabic),
            kind: policyLabel(context, 'privacy'),
            date: l('Sample', 'نموذج'),
            onTap: () {
              m.selected = app;
              m.policy = 'privacy';
              m.go('report');
            },
          ),
          smallGap,
        ],
        if (m.guest)
          TextButton(
            onPressed: () => m.go('signup'),
            child: Text(
              l(
                'Create an account to save reports',
                'أنشئ حساباً لحفظ التقارير',
              ),
            ),
          ),
      ],
    );
  }
}
