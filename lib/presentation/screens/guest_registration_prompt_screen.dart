import 'screen_support.dart';

class GuestRegistrationPromptScreen extends StatelessWidget {
  const GuestRegistrationPromptScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final m = LensScope.of(context);
    String l(String en, String ar) => context.l(en, ar);
    return LensPage(
      children: [
        StateMessage(
          icon: Icons.bookmark_add_outlined,
          title: l(
            'Keep your reports in one place',
            'احتفظ بتقاريرك في مكان واحد',
          ),
          message: l(
            'Create a demo account to save reports in this session. You can keep exploring as a guest.',
            'أنشئ حساباً تجريبياً لحفظ التقارير في هذه الجلسة. يمكنك متابعة الاستكشاف كضيف.',
          ),
          action: Column(
            children: [
              PrimaryButton(
                label: l('Create Account', 'إنشاء حساب'),
                onPressed: () => m.go('signup'),
              ),
              gap,
              SecondaryButton(
                label: l('Log In', 'تسجيل الدخول'),
                onPressed: () => m.go('login'),
              ),
              TextButton(
                onPressed: m.back,
                child: Text(l('Keep exploring', 'متابعة الاستكشاف')),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
