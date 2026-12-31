import 'screen_support.dart';

class ApplicationDetailsScreen extends StatelessWidget {
  const ApplicationDetailsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final m = LensScope.of(context);
    String l(String en, String ar) => context.l(en, ar);
    return LensPage(
      children: [
        LensPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ApplicationIcon(name: m.selected.name, size: 64),
              gap,
              Text(
                m.selected.title(m.arabic),
                style: Theme.of(context).textTheme.headlineLarge,
              ),
              smallGap,
              Text(m.selected.subtitle(m.arabic)),
            ],
          ),
        ),
        largeGap,
        SectionHeader(title: l('Policy documents', 'وثائق السياسة')),
        smallGap,
        LensPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                policyLabel(context, 'both'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              smallGap,
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: SourceStatusBadge(
                  label: l('Available policy links will be checked automatically', 'سيتم البحث تلقائياً عن روابط السياسات المتوفرة'),
                ),
              ),
              gap,
              SecondaryButton(
                label: l('Analyze both documents', 'حلّل الوثيقتين معاً'),
                onPressed: () => m.selectPolicy('both'),
              ),
            ],
          ),
        ),

      ],
    );
  }
}
