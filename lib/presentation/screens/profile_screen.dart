import 'screen_support.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final m = LensScope.of(context);
    String l(String en, String ar) => context.l(en, ar);
    return LensPage(
      back: false,
      children: [
        ScreenHeader(
          title: l('Profile', 'الملف الشخصي'),
          subtitle: l(
            'Manage your PolicyLens experience.',
            'أدر تجربتك مع بوليسي لينز.',
          ),
        ),
        gap,
        LensPanel(
          child: Row(
            children: [
              const CircleAvatar(
                radius: 28,
                backgroundColor: LensColors.pale,
                child: Icon(Icons.person, color: LensColors.blue, size: 30),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  m.guest ? l('Guest', 'ضيف') : m.name,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ],
          ),
        ),
        gap,
        SettingsTile(
          icon: Icons.language,
          title: l('Language', 'اللغة'),
          subtitle: m.arabic ? 'العربية' : 'English',
          onTap: () => m.go('language'),
        ),
        if (!m.guest) ...[
          SettingsTile(
            icon: Icons.manage_accounts_outlined,
            title: l('Account Settings', 'إعدادات الحساب'),
            onTap: () => m.go('account'),
          ),
          SettingsTile(
            icon: Icons.credit_card,
            title: l('Subscription & Credits', 'الاشتراك والأرصدة'),
            onTap: () => m.go('credits'),
          ),
          if (m.error == 'logout')
            Text(l(
              'Sign-out failed. You are still signed in. Please try again.',
              'تعذر تسجيل الخروج. ما زلت مسجّل الدخول. حاول مجددًا.',
            )),
          TextButton(
            onPressed: m.signingOut ? null : m.logout,
            child: Text(l('Log out', 'تسجيل الخروج')),
          ),
        ] else ...[
          gap,
          PrimaryButton(
            label: l('Create Account', 'إنشاء حساب'),
            onPressed: () => m.go('signup'),
          ),
          TextButton(
            onPressed: () => m.go('login'),
            child: Text(l('Log In', 'تسجيل الدخول')),
          ),
        ],
        SettingsTile(
          icon: Icons.help_outline,
          title: l('Help and support', 'المساعدة والدعم'),
          subtitle: l('About this prototype', 'حول النموذج التجريبي'),
        ),
      ],
    );
  }
}
