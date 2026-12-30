import 'screen_support.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  TextEditingController? searchController;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    searchController ??= TextEditingController(
      text: LensScope.of(context).query,
    );
  }

  @override
  void dispose() {
    searchController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = LensScope.of(context);
    String l(String en, String ar) => context.l(en, ar);
    final categories = m.categories;
    final results = m.results;
    return LensPage(
      back: false,
      itemCount: results.length,
      itemBuilder: (context, index) {
        final app = results[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: ApplicationCard(
            name: app.title(m.arabic),
            iconName: app.name,
            category: app.subtitle(m.arabic),
            onTap: () => m.selectApp(app),
          ),
        );
      },
      children: [
        ScreenHeader(
          title: l('Explore apps', 'استكشف التطبيقات'),
          subtitle: l(
            'Search in English or Arabic, or browse by category.',
            'ابحث بالعربية أو الإنجليزية أو تصفح حسب الفئة.',
          ),
        ),
        gap,
        ApplicationSearchField(
          controller: searchController,
          onClear: () {
            searchController!.clear();
            m.updateQuery('');
          },
          onChanged: (value) {
            if (value.trim().isNotEmpty && m.category.isNotEmpty) {
              m.selectCategory(m.category);
            }
            m.updateQuery(value);
          },
        ),
        if (m.query.trim().isEmpty) ...[
          largeGap,
          SectionHeader(title: l('Categories', 'الفئات')),
          smallGap,
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: m.category,
            decoration: const InputDecoration(),
            items: [
              DropdownMenuItem(
                value: '',
                child: Text(l('All categories', 'كل الفئات')),
              ),
              for (final cat in categories)
                DropdownMenuItem(
                  value: cat.$1,
                  child: Text(cat.$2, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (value) {
              if (value != null && value != m.category) m.selectCategory(value);
            },
          ),
        ],
        largeGap,
        SectionHeader(
          title: m.query.trim().isEmpty
              ? l('Applications', 'التطبيقات')
              : l('Search results', 'نتائج البحث'),
        ),
        Text(l('${results.length} applications', '${results.length} تطبيقات')),
        smallGap,
        if (results.isEmpty)
          StateMessage(
            icon: Icons.search_off,
            title: l('No applications found', 'لم يتم العثور على تطبيقات'),
            message: l(
              'Try a shorter name or paste a policy URL.',
              'جرّب اسماً أقصر أو الصق رابط السياسة.',
            ),
            action: SecondaryButton(
              label: l('Paste policy URL', 'الصق رابط السياسة'),
              onPressed: m.enterCustomPolicy,
            ),
          ),
      ],
    );
  }
}
