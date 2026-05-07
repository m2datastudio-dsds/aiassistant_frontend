import 'package:flutter/material.dart';
import '../localization/app_strings.dart';

class AuthPage extends StatelessWidget {
  const AuthPage({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.highlights,
    required this.form,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final List<AuthHighlight> highlights;
  final Widget form;

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final wide = screenWidth >= 760;
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final strings = AppStrings.of(context);

    return Scaffold(
      backgroundColor: dark ? const Color(0xFF070A12) : const Color(0xFFF2F5FA),
      body: SafeArea(
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: dark
                  ? const [Color(0xFF0B1220), Color(0xFF101827)]
                  : const [Color(0xFFF7FAFD), Color(0xFFE8EEF7)],
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                top: -80,
                right: -30,
                child: _BackdropOrb(
                  size: 220,
                  color: (dark ? const Color(0xFF3F73F4) : const Color(0xFFB8C6FF))
                      .withValues(alpha: dark ? 0.18 : 0.28),
                ),
              ),
              Positioned(
                top: 140,
                left: -60,
                child: _BackdropOrb(
                  size: 180,
                  color: (dark ? const Color(0xFF14B8A6) : const Color(0xFF9ED8D1))
                      .withValues(alpha: dark ? 0.14 : 0.20),
                ),
              ),
              Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: wide ? 1040 : 520),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      wide ? 24 : 18,
                      wide ? 28 : 20,
                      wide ? 24 : 18,
                      18,
                    ),
                    child: wide
                        ? SingleChildScrollView(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _AuthBrandBar(theme: theme, strings: strings),
                                const SizedBox(height: 18),
                                _AuthShell(
                                  child: IntrinsicHeight(
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        Expanded(
                                          child: _AuthIntro(
                                            icon: icon,
                                            title: title,
                                            subtitle: subtitle,
                                            highlights: highlights,
                                            wide: true,
                                          ),
                                        ),
                                        Expanded(child: form),
                                      ],
                                    ),
                                  ),
                                ),
                                _AuthFooter(strings: strings),
                              ],
                            ),
                          )
                        : ListView(
                            children: [
                              _AuthBrandBar(theme: theme, strings: strings),
                              const SizedBox(height: 14),
                              _AuthShell(
                                child: Column(
                                  children: [
                                    _AuthIntro(
                                      icon: icon,
                                      title: title,
                                      subtitle: subtitle,
                                      highlights: highlights,
                                      wide: false,
                                    ),
                                    form,
                                  ],
                                ),
                              ),
                              _AuthFooter(strings: strings),
                            ],
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AuthShell extends StatelessWidget {
  const _AuthShell({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ClipRRect(
      borderRadius: BorderRadius.circular(32),
      child: Container(
        decoration: BoxDecoration(
          color: dark
              ? const Color(0xFF0F1728).withValues(alpha: 0.94)
              : Colors.white.withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(32),
          border: Border.all(
            color: dark ? const Color(0xFF23324A) : const Color(0xFFDCE4F0),
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0F1728).withValues(alpha: 0.08),
              blurRadius: 34,
              offset: const Offset(0, 18),
            ),
          ],
        ),
        child: child,
      ),
    );
  }
}

class AuthHighlight {
  const AuthHighlight({required this.icon, required this.label});

  final IconData icon;
  final String label;
}

class AuthPanel extends StatelessWidget {
  const AuthPanel({
    super.key,
    required this.title,
    required this.subtitle,
    required this.children,
  });

  final String title;
  final String subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final compact = MediaQuery.sizeOf(context).width < 760;
    final dark = theme.brightness == Brightness.dark;

    return Theme(
      data: theme.copyWith(
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: dark ? const Color(0xFF162033) : const Color(0xFFF7F9FC),
          hintStyle: TextStyle(
            color: dark ? const Color(0xFF9FB0C7) : const Color(0xFF9DA9B8),
            fontSize: 15,
          ),
          prefixIconColor: dark ? const Color(0xFF9FB0C7) : const Color(0xFF607086),
          suffixIconColor: dark ? const Color(0xFF9FB0C7) : const Color(0xFF607086),
          contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
          border: OutlineInputBorder(
            borderRadius: const BorderRadius.all(Radius.circular(18)),
            borderSide: BorderSide(
              color: dark ? const Color(0xFF2A3954) : const Color(0xFFD6DFEA),
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: const BorderRadius.all(Radius.circular(18)),
            borderSide: BorderSide(
              color: dark ? const Color(0xFF2A3954) : const Color(0xFFD6DFEA),
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: const BorderRadius.all(Radius.circular(18)),
            borderSide: const BorderSide(color: Color(0xFF4F6EF7), width: 1.6),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: const BorderRadius.all(Radius.circular(18)),
            borderSide: const BorderSide(color: Color(0xFFD92D20)),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: const BorderRadius.all(Radius.circular(18)),
            borderSide: const BorderSide(color: Color(0xFFD92D20), width: 1.4),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF163B8C),
            foregroundColor: Colors.white,
            minimumSize: const Size(48, 58),
            textStyle: theme.textTheme.titleMedium?.copyWith(
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: dark ? const Color(0xFFAFC4FF) : const Color(0xFF163B8C),
            minimumSize: const Size(48, 58),
            side: BorderSide(
              color: dark ? const Color(0xFF2A3954) : const Color(0xFFD6DFEA),
            ),
            textStyle: theme.textTheme.titleMedium?.copyWith(
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
          ),
        ),
      ),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: dark ? const Color(0xFF0F1728) : Colors.white,
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            compact ? 22 : 48,
            compact ? 24 : 48,
            compact ? 22 : 48,
            compact ? 26 : 48,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: dark ? const Color(0xFFF8FAFC) : const Color(0xFF111827),
                  fontSize: compact ? 28 : 32,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: dark ? const Color(0xFF9FB0C7) : const Color(0xFF667085),
                  fontSize: 15,
                  height: 1.45,
                ),
              ),
              SizedBox(height: compact ? 28 : 42),
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}

class AuthFieldLabel extends StatelessWidget {
  const AuthFieldLabel({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        label.toUpperCase(),
        style: theme.textTheme.labelSmall?.copyWith(
          color: dark ? const Color(0xFF9FB0C7) : const Color(0xFF607086),
          fontWeight: FontWeight.w800,
          letterSpacing: 1.1,
        ),
      ),
    );
  }
}

class AuthPasswordField extends StatefulWidget {
  const AuthPasswordField({
    super.key,
    required this.controller,
    required this.label,
    this.textInputAction,
    this.onSubmitted,
    this.validator,
  });

  final TextEditingController controller;
  final String label;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final FormFieldValidator<String>? validator;

  @override
  State<AuthPasswordField> createState() => _AuthPasswordFieldState();
}

class _AuthPasswordFieldState extends State<AuthPasswordField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      obscureText: _obscure,
      textInputAction: widget.textInputAction,
      onFieldSubmitted: widget.onSubmitted,
      validator: widget.validator,
      decoration: InputDecoration(
        hintText: widget.label,
        prefixIcon: const Icon(Icons.lock_outline),
        suffixIcon: IconButton(
          tooltip: _obscure
              ? AppStrings.of(context).showPassword
              : AppStrings.of(context).hidePassword,
          onPressed: () => setState(() => _obscure = !_obscure),
          icon: Icon(
            _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          ),
        ),
      ),
    );
  }
}

class AuthErrorText extends StatelessWidget {
  const AuthErrorText({super.key, required this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    if (message == null) return const SizedBox.shrink();

    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        message!,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.error,
        ),
      ),
    );
  }
}

class _AuthIntro extends StatelessWidget {
  const _AuthIntro({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.highlights,
    required this.wide,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final List<AuthHighlight> highlights;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: EdgeInsets.fromLTRB(
        wide ? 48 : 22,
        wide ? 48 : 24,
        wide ? 48 : 22,
        wide ? 48 : 28,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0E1B34), Color(0xFF163B8C)],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const _IntroTag(),
          SizedBox(height: wide ? 28 : 20),
          _HeroIcon(icon: icon),
          SizedBox(height: wide ? 36 : 26),
          Text(
            title,
            style: theme.textTheme.headlineMedium?.copyWith(
              color: Colors.white,
              fontSize: wide ? 34 : 28,
              fontWeight: FontWeight.w700,
              height: 1.08,
              letterSpacing: 0,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            subtitle,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: const Color(0xFFD7E2F1),
              fontSize: wide ? 18 : 15,
              height: 1.55,
              letterSpacing: 0,
            ),
          ),
          SizedBox(height: wide ? 34 : 26),
          Container(height: 1, color: const Color(0xFF35528F)),
          SizedBox(height: wide ? 28 : 22),
          Column(
            children: highlights
                .map((highlight) => _AuthHighlightRow(highlight: highlight))
                .toList(),
          ),
        ],
      ),
    );
  }
}

class _HeroIcon extends StatelessWidget {
  const _HeroIcon({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 76,
      height: 76,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Icon(icon, color: Colors.white, size: 32),
    );
  }
}

class _HighlightIconBox extends StatelessWidget {
  const _HighlightIconBox({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Icon(icon, color: const Color(0xFFD6DDE8), size: 24),
    );
  }
}

class _AuthHighlightRow extends StatelessWidget {
  const _AuthHighlightRow({required this.highlight});

  final AuthHighlight highlight;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          _HighlightIconBox(icon: highlight.icon),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              highlight.label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AuthFooter extends StatelessWidget {
  const _AuthFooter({required this.strings});

  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.only(top: 28, bottom: 8),
      child: Text(
        strings.authFooter,
        textAlign: TextAlign.center,
        style: theme.textTheme.bodySmall?.copyWith(
          color: dark ? const Color(0xFF8FA0B7) : const Color(0xFF6B778C),
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class _AuthBrandBar extends StatelessWidget {
  const _AuthBrandBar({required this.theme, required this.strings});

  final ThemeData theme;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: const LinearGradient(
              colors: [Color(0xFF163B8C), Color(0xFF3F73F4)],
            ),
          ),
          child: const Icon(Icons.auto_awesome_rounded, color: Colors.white),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                strings.appTitle,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: dark ? const Color(0xFFF8FAFC) : const Color(0xFF0F1728),
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                strings.secureWorkspaceAccess,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: dark ? const Color(0xFF9FB0C7) : const Color(0xFF607086),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _IntroTag extends StatelessWidget {
  const _IntroTag();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
      ),
      child: Text(
        AppStrings.of(context).workspaceAccess,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
        ),
      ),
    );
  }
}

class _BackdropOrb extends StatelessWidget {
  const _BackdropOrb({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
        ),
      ),
    );
  }
}
