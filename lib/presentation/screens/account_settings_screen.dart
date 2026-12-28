import 'screen_support.dart';

class AccountSettingsScreen extends StatefulWidget {
  const AccountSettingsScreen({super.key});
  @override
  State<AccountSettingsScreen> createState() => _AccountSettingsScreenState();
}

class _AccountSettingsScreenState extends State<AccountSettingsScreen> {
  bool tips = false;
  @override
  Widget build(BuildContext context) {
    final m = LensScope.of(context);
    String l(String en, String ar) => context.l(en, ar);
    return LensPage(
      children: [
        ScreenHeader(
          title: l('Account Settings', 'إعدادات الحساب'),
          subtitle: l(
            'Demo changes stay in this session only.',
            'تبقى التغييرات التجريبية في هذه الجلسة فقط.',
          ),
        ),
        gap,
        LensTextField(
          label: l('Full name', 'الاسم الكامل'),
          hint: m.name,
          onChanged: (v) {
            if (v.trim().isNotEmpty) m.name = v.trim();
          },
        ),
        gap,
        LensTextField(label: l('Email', 'البريد الإلكتروني')),
        gap,
        CheckboxListTile(
          value: tips,
          onChanged: (v) => setState(() => tips = v ?? false),
          title: Text(l('Show privacy tips', 'عرض نصائح الخصوصية')),
        ),
        PrimaryButton(
          label: l('Save changes', 'حفظ التغييرات'),
          onPressed: m.back,
        ),
        SettingsTile(
          icon: Icons.lock_outline,
          title: l('Password settings', 'إعدادات كلمة المرور'),
          onTap: () => m.go('forgot'),
        ),
        TextButton(
          onPressed: m.logout,
          child: Text(l('Log out', 'تسجيل الخروج')),
        ),
      ],
    );
  }
}
