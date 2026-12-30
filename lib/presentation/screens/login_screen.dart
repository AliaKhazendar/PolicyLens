import 'package:supabase_flutter/supabase_flutter.dart';

import 'screen_support.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  bool loading = false;
  String? formError;

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> login(LensViewModel model) async {
    final email = emailController.text.trim();
    final password = passwordController.text;
    String? validation;
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      validation = 'Enter a valid email address.';
    } else if (password.isEmpty) {
      validation = 'Enter your password.';
    } else if (model.supabaseService == null) {
      validation = 'Login is unavailable. Supabase is not configured.';
    }
    if (validation != null) {
      setState(() => formError = validation);
      return;
    }

    setState(() {
      loading = true;
      formError = null;
    });
    try {
      final response = await model.supabaseService!.signInWithPassword(
        email: email,
        password: password,
      );
      if (!mounted) return;
      if (response.user == null || response.session == null) {
        setState(() => formError = 'Login did not complete. Please try again.');
      } else {
        model.name = (response.user!.userMetadata?['full_name'] as String?) ??
            response.user!.email?.split('@').first ??
            'User';
        model.enter(false);
      }
    } on AuthException catch (e) {
      if (mounted) setState(() => formError = e.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => formError =
              'Could not log in. Check your connection and try again.',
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
          title: l('Log In', 'تسجيل الدخول'),
          subtitle: l(
            'Sign in to your PolicyLens account.',
            'سجّل الدخول إلى حسابك في PolicyLens.',
          ),
        ),
        largeGap,
        LensTextField(
          label: l('Email', 'البريد الإلكتروني'),
          icon: Icons.mail_outline,
          controller: emailController,
          keyboardType: TextInputType.emailAddress,
        ),
        gap,
        LensTextField(
          label: l('Password', 'كلمة المرور'),
          obscure: true,
          icon: Icons.lock_outline,
          controller: passwordController,
        ),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: TextButton(
            onPressed: loading ? null : () => m.go('forgot'),
            child: Text(l('Forgot Password?', 'نسيت كلمة المرور؟')),
          ),
        ),
        if (formError != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(formError!, style: const TextStyle(color: LensColors.red)),
          ),
        PrimaryButton(
          label: loading ? l('Logging in…', 'جارٍ تسجيل الدخول…') : l('Log In', 'تسجيل الدخول'),
          onPressed: loading ? null : () => login(m),
        ),
        TextButton(
          onPressed: loading ? null : () => m.go('signup'),
          child: Text(l('Create Account', 'إنشاء حساب')),
        ),
      ],
    );
  }
}
