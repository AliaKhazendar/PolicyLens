import 'screen_support.dart';

class LanguageScreen extends StatelessWidget {
  const LanguageScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final m = LensScope.of(context);
    return LensPage(
      children: [
        ScreenHeader(
          title: context.l('App language', 'لغة التطبيق'),
          subtitle: context.l(
            'Choose how menus, reports and navigation are displayed.',
            'اختر لغة عرض القوائم والتقارير والتنقل.',
          ),
        ),
        gap,
        for (final item in [(false, 'English'), (true, 'العربية')]) ...[
          LensPanel(
            padding: EdgeInsets.zero,
            child: ListTile(
              title: Text(item.$2),
              selected: m.arabic == item.$1,
              trailing: Icon(
                m.arabic == item.$1
                    ? Icons.check_circle
                    : Icons.radio_button_unchecked,
                color: m.arabic == item.$1 ? LensColors.blue : LensColors.muted,
              ),
              onTap: () => m.language(item.$1),
            ),
          ),
          smallGap,
        ],
      ],
    );
  }
}
