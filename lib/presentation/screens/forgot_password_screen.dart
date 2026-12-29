import 'screen_support.dart';

class ForgotPasswordScreen extends StatelessWidget {
  const ForgotPasswordScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final m = LensScope.of(context);
    String l(String en, String ar) => context.l(en, ar);
    return LensPage(
      children: [
        ScreenHeader(
          title: l('Forgot Password', 'نسيت كلمة المرور'),
          subtitle: l(
            'Preview the password reset flow.',
            'معاينة إعادة تعيين كلمة المرور.',
          ),
        ),
        largeGap,
        LensTextField(label: l('Email', 'البريد الإلكتروني')),
        gap,
        PrimaryButton(
          label: l('Send Reset Link · demo', 'إرسال رابط الإعادة · تجريبي'),
          onPressed: () => m.go('reset'),
        ),
        TextButton(
          onPressed: () => m.go('login'),
          child: Text(l('Back to Login', 'العودة لتسجيل الدخول')),
        ),
      ],
    );
  }
}
