import 'package:flutter/material.dart';

import '../localization/app_strings.dart';
import '../net/api_client.dart';
import '../net/auth_api.dart';
import 'auth_components.dart';
import 'conversations_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _fullName = TextEditingController();
  final _org = TextEditingController();
  final _auth = AuthApi();

  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _fullName.dispose();
    _org.dispose();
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
      await _auth.register(
        email: _email.text.trim(),
        password: _password.text,
        organizationName: _org.text.trim(),
        fullName: _fullName.text.trim().isEmpty ? null : _fullName.text.trim(),
      );
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const ConversationsScreen()),
        (_) => false,
      );
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = strings.registrationFailed);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String? _validateRequired(String? value, String label, AppStrings strings) {
    if ((value ?? '').trim().isEmpty) return '$label ${strings.requiredSuffix}';
    return null;
  }

  String? _validateEmail(String? value, AppStrings strings) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return strings.emailRequired;
    if (!email.contains('@')) return strings.enterValidEmail;
    return null;
  }

  String? _validatePassword(String? value, AppStrings strings) {
    final password = value ?? '';
    if (password.isEmpty) return strings.passwordRequired;
    if (password.length < 6) return strings.passwordMinLength;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return AuthPage(
      icon: Icons.person_add_alt_1_outlined,
      title: strings.createYourAccount,
      subtitle: strings.registerSubtitle,
      highlights: [
        AuthHighlight(
          icon: Icons.account_circle_outlined,
          label: strings.accountSetup,
        ),
        AuthHighlight(icon: Icons.lock_outline, label: strings.protectedLogin),
        AuthHighlight(icon: Icons.tune_outlined, label: strings.readyToExpand),
      ],
      form: Form(
        key: _formKey,
        child: AuthPanel(
          title: strings.register,
          subtitle: strings.enterDetails,
          children: [
            AuthFieldLabel(label: strings.organization),
            TextFormField(
              controller: _org,
              textInputAction: TextInputAction.next,
              validator: (value) {
                return _validateRequired(value, strings.organizationName, strings);
              },
              decoration: InputDecoration(
                hintText: strings.organizationName,
                prefixIcon: Icon(Icons.business_outlined),
              ),
            ),
            const SizedBox(height: 22),
            AuthFieldLabel(label: strings.fullName),
            TextFormField(
              controller: _fullName,
              textCapitalization: TextCapitalization.words,
              autofillHints: const [AutofillHints.name],
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                hintText: strings.fullNameOptional,
                prefixIcon: Icon(Icons.badge_outlined),
              ),
            ),
            const SizedBox(height: 22),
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
              label: strings.passwordMin6Label,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) {
                if (!_loading) _submit();
              },
              validator: (value) => _validatePassword(value, strings),
            ),
            const SizedBox(height: 16),
            AuthErrorText(message: _error),
            FilledButton.icon(
              onPressed: _loading ? null : _submit,
              icon: _loading
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.person_add_alt_1_outlined),
              label: Text(strings.createAccount),
            ),
            const SizedBox(height: 10),
            TextButton.icon(
              onPressed: _loading ? null : () => Navigator.of(context).pop(),
              icon: const Icon(Icons.arrow_back),
              label: Text(strings.backToLogin),
            ),
          ],
        ),
      ),
    );
  }
}

