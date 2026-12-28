import 'screen_support.dart';

class ResetConfirmationScreen extends StatelessWidget {
  const ResetConfirmationScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final m = LensScope.of(context);
    String l(String en, String ar) => context.l(en, ar);
    return LensPage(
      children: [
        StateMessage(
          icon: Icons.mark_email_read_outlined,
          title: l('Reset request confirmed', 'تم تأكيد طلب الإعادة'),
          message: l(
            'In this demo, no email is sent.',
            'في هذه المعاينة لا يتم إرسال بريد إلكتروني.',
          ),
          action: PrimaryButton(
            label: l('Back to Login', 'العودة لتسجيل الدخول'),
            onPressed: () => m.go('login', replace: true),
          ),
        ),
      ],
    );
  }
}
