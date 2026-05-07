import 'package:flutter/material.dart';

import '../localization/app_strings.dart';
import '../net/api_client.dart';
import '../net/auth_api.dart';
import 'auth_components.dart';
import 'conversations_screen.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _auth = AuthApi();

  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final strings = AppStrings.of(context);
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await _auth.login(email: _email.text.trim(), password: _password.text);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const ConversationsScreen()),
      );
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = strings.loginFailed);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String? _validateEmail(String? value, AppStrings strings) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return strings.emailRequired;
    if (!email.contains('@')) return strings.enterValidEmail;
    return null;
  }

  String? _validatePassword(String? value, AppStrings strings) {
    if ((value ?? '').isEmpty) return strings.passwordRequired;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return AuthPage(
      icon: Icons.shield,
      title: strings.welcomeBack,
      subtitle: strings.signInSubtitle,
      highlights: [
        AuthHighlight(
          icon: Icons.verified_user_outlined,
          label: strings.secureAccess,
        ),
        AuthHighlight(icon: Icons.speed_outlined, label: strings.fastSignIn),
        AuthHighlight(
          icon: Icons.devices_outlined,
          label: strings.crossDeviceReady,
        ),
      ],
      form: Form(
        key: _formKey,
        child: AuthPanel(
          title: strings.signIn,
          subtitle: strings.enterDetails,
          children: [
            AuthFieldLabel(label: strings.email),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              textInputAction: TextInputAction.next,
              validator: (value) => _validateEmail(value, strings),
              decoration: InputDecoration(
                hintText: strings.email,
                prefixIcon: const Icon(Icons.alternate_email),
              ),
            ),
            const SizedBox(height: 22),
            AuthFieldLabel(label: strings.password),
            AuthPasswordField(
              controller: _password,
              label: strings.password,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) {
                if (!_loading) _submit();
              },
              validator: (value) => _validatePassword(value, strings),
            ),
            const SizedBox(height: 54),
            AuthErrorText(message: _error),
            FilledButton.icon(
              onPressed: _loading ? null : _submit,
              icon: _loading
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.login),
              label: Text(strings.login),
            ),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              onPressed: _loading
                  ? null
                  : () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const RegisterScreen()),
                      );
                    },
              icon: const Icon(Icons.person_add_alt_1_outlined),
              label: Text(strings.createAccount),
            ),
          ],
        ),
      ),
    );
  }
}

