import 'screen_support.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CreateAccountScreen extends StatefulWidget {
  const CreateAccountScreen({super.key});
  @override
  State<CreateAccountScreen> createState() => _CreateAccountScreenState();
}

class _CreateAccountScreenState extends State<CreateAccountScreen> {
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmController = TextEditingController();
  bool accepted = false, loading = false;
  String? formError, statusMessage;

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmController.dispose();
    super.dispose();
  }

  Future<void> createAccount(LensViewModel model) async {
    final name = nameController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text;
    final confirm = confirmController.text;
    String? validation;
    if (name.isEmpty) {
      validation = 'Enter your full name.';
    } else if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      validation = 'Enter a valid email address.';
    } else if (password.length <= 8 ||
        !RegExp(r'[A-Za-z]').hasMatch(password) ||
        !RegExp(r'\d').hasMatch(password) ||
        !RegExp(r'[^A-Za-z0-9]').hasMatch(password)) {
      validation =
          'Use at least 9 characters, including a letter, number, and symbol.';
    } else if (password != confirm) {
      validation = 'Passwords do not match.';
    } else if (!accepted) {
      validation = 'Accept the terms to continue.';
    } else if (model.supabaseService == null) {
      validation =
          'Account creation is unavailable. Supabase is not configured.';
    }
    if (validation != null) {
      setState(() {
        formError = validation;
        statusMessage = null;
      });
      return;
    }

    setState(() {
      loading = true;
      formError = null;
      statusMessage = null;
    });
    try {
      final response = await model.supabaseService!.signUp(
        email: email,
        password: password,
        fullName: name,
      );
      if (!mounted) return;
      if (response.user == null) {
        setState(
          () => formError =
              'Account creation did not complete. Please try again.',
        );
      } else if (response.session != null) {
        if (model.supabaseService?.currentUser?.id == response.user!.id) {
          model.enter(false);
        }
      } else {
        setState(() => statusMessage = 'Account created successfully.');
      }
    } on AuthException catch (e) {
      if (mounted) setState(() => formError = e.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => formError =
              'Could not create your account. Check your connection and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = LensScope.of(context);
    String l(String en, String ar) => context.l(en, ar);
    return LensPage(
      children: [
        ScreenHeader(
          title: l('Create Account', 'إنشاء حساب'),
          subtitle: l(
            'Create your PolicyLens account.',
            'أنشئ حسابك في PolicyLens.',
          ),
        ),
        largeGap,
        LensTextField(
          label: l('Full name', 'الاسم الكامل'),
          controller: nameController,
          textCapitalization: TextCapitalization.words,
        ),
        gap,
        LensTextField(
          label: l('Email', 'البريد الإلكتروني'),
          controller: emailController,
          keyboardType: TextInputType.emailAddress,
        ),
        gap,
        LensTextField(
          label: l('Password', 'كلمة المرور'),
          controller: passwordController,
          obscure: true,
        ),
        gap,
        LensTextField(
          label: l('Confirm Password', 'تأكيد كلمة المرور'),
          controller: confirmController,
          obscure: true,
        ),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          value: accepted,
          onChanged: loading
              ? null
              : (v) => setState(() {
                  accepted = v ?? false;
                  formError = null;
                }),
          title: Text(
            l('I accept the demo terms', 'أوافق على الشروط التجريبية'),
          ),
        ),
        if (formError != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              formError!,
              style: const TextStyle(color: LensColors.red),
            ),
          ),
        if (statusMessage != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              statusMessage!,
              style: const TextStyle(color: LensColors.blue),
            ),
          ),
        gap,
        PrimaryButton(
          label: loading
              ? l('Creating account…', 'جارٍ إنشاء الحساب…')
              : l('Create Account', 'إنشاء حساب'),
          onPressed: loading ? null : () => createAccount(m),
        ),
      ],
    );
  }
}
