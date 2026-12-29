import 'screen_support.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final m = LensScope.of(context);
    String l(String en, String ar) => context.l(en, ar);
    return LensPage(
      children: [
        ScreenHeader(
          title: l('Log In', 'تسجيل الدخول'),
          subtitle: l(
            'Use demo details to explore your account view.',
            'استخدم بيانات تجريبية لاستكشاف الحساب.',
          ),
        ),
        largeGap,
        LensTextField(
          label: l('Email', 'البريد الإلكتروني'),
          icon: Icons.mail_outline,
        ),
        gap,
        LensTextField(
          label: l('Password', 'كلمة المرور'),
          obscure: true,
          icon: Icons.lock_outline,
        ),
        TextButton(
          onPressed: () => m.go('forgot'),
          child: Text(l('Forgot Password?', 'نسيت كلمة المرور؟')),
        ),
        PrimaryButton(
          label: l('Log In', 'تسجيل الدخول'),
          onPressed: () => m.enter(false),
        ),
        gap,
        SecondaryButton(
          label: l('Continue with Google · demo', 'المتابعة مع جوجل · تجريبي'),
          onPressed: () => m.enter(false),
        ),
        TextButton(
          onPressed: () => m.go('signup'),
          child: Text(l('Create Account', 'إنشاء حساب')),
        ),
      ],
    );
  }
}
