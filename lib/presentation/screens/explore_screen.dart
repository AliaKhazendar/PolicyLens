import 'screen_support.dart';

class ExploreScreen extends StatelessWidget {
  const ExploreScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final m = LensScope.of(context);
    String l(String en, String ar) => context.l(en, ar);
    final categories = [
      ('Social Media', l('Social Media', 'التواصل الاجتماعي')),
      ('Communication', l('Communication', 'التواصل')),
      ('Entertainment', l('Entertainment', 'الترفيه')),
      ('Productivity', l('Productivity', 'الإنتاجية')),
      ('Shopping', l('Shopping', 'التسوق')),
    ];
    return LensPage(
      back: false,
      children: [
        ScreenHeader(
          title: l('Explore apps', 'استكشف التطبيقات'),
          subtitle: l(
            'Search in English or Arabic, or browse by category.',
            'ابحث بالعربية أو الإنجليزية أو تصفح حسب الفئة.',
          ),
        ),
        gap,
        ApplicationSearchField(onChanged: m.updateQuery),
        if (m.query.isEmpty) ...[
          largeGap,
          SectionHeader(title: l('Categories', 'الفئات')),
          smallGap,
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final cat in categories)
                CategoryChip(
                  label: cat.$2,
                  selected: m.category == cat.$1,
                  onTap: () => m.selectCategory(cat.$1),
                ),
            ],
          ),
        ],
        largeGap,
        SectionHeader(
          title: m.query.isEmpty
              ? l('Popular Applications', 'التطبيقات الشائعة')
              : l('Search results', 'نتائج البحث'),
        ),
        smallGap,
        if (m.results.isEmpty)
          StateMessage(
            icon: Icons.search_off,
            title: l('No applications found', 'لم يتم العثور على تطبيقات'),
            message: l(
              'Try a shorter name or enter a policy.',
              'جرّب اسماً أقصر أو أدخل سياسة.',
            ),
            action: SecondaryButton(
              label: l('Enter a policy', 'أدخل سياسة'),
              onPressed: () => m.selectPolicy('privacy'),
            ),
          ),
        for (final app in m.results) ...[
          ApplicationCard(
            name: app.title(m.arabic),
            category: app.subtitle(m.arabic),
            onTap: () => m.selectApp(app),
          ),
          smallGap,
        ],
        if (m.query.isEmpty && m.category.isEmpty) ...[
          largeGap,
          SectionHeader(title: l('Sample Reports', 'تقارير نموذجية')),
          smallGap,
          TextButton(
            onPressed: () {
              m.selected = demoApplications.first;
              m.policy = 'privacy';
              m.go('report');
            },
            child: Text(
              l(
                'Facebook Privacy Policy · Sample',
                'سياسة خصوصية فيسبوك · نموذج',
              ),
            ),
          ),
        ],
      ],
    );
  }
}
