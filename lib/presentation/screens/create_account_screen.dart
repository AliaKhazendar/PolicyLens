import 'screen_support.dart';

class CreateAccountScreen extends StatefulWidget {
  const CreateAccountScreen({super.key});
  @override
  State<CreateAccountScreen> createState() => _CreateAccountScreenState();
}

class _CreateAccountScreenState extends State<CreateAccountScreen> {
  bool accepted = false;
  @override
  Widget build(BuildContext context) {
    final m = LensScope.of(context);
    String l(String en, String ar) => context.l(en, ar);
    return LensPage(
      children: [
        ScreenHeader(
          title: l('Create Account', 'إنشاء حساب'),
          subtitle: l(
            'Demo details stay in this session.',
            'تبقى البيانات في هذه الجلسة.',
          ),
        ),
        largeGap,
        LensTextField(
          label: l('Full name', 'الاسم الكامل'),
          onChanged: (v) {
            if (v.trim().isNotEmpty) m.name = v.trim();
          },
        ),
        gap,
        LensTextField(label: l('Email', 'البريد الإلكتروني')),
        gap,
        LensTextField(label: l('Password', 'كلمة المرور'), obscure: true),
        gap,
        LensTextField(
          label: l('Confirm Password', 'تأكيد كلمة المرور'),
          obscure: true,
        ),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          value: accepted,
          onChanged: (v) {
            setState(() => accepted = v ?? false);
          },
          title: Text(
            l('I accept the demo terms', 'أوافق على الشروط التجريبية'),
          ),
        ),
        if (m.error != null && !accepted)
          Text(
            l('Accept the terms to continue.', 'وافق على الشروط للمتابعة.'),
            style: const TextStyle(color: LensColors.red),
          ),
        gap,
        PrimaryButton(
          label: l('Create Account', 'إنشاء حساب'),
          onPressed: () {
            if (accepted) {
              m.enter(false);
            } else {
              m.invalid();
            }
          },
        ),
      ],
    );
  }
}
