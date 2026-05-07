import 'dart:ui';

import 'package:flutter/material.dart';

import '../accessibility/accessibility_controller.dart';

class PremiumBackground extends StatelessWidget {
  const PremiumBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final highContrast =
        AccessibilityScope.of(context).settings.highContrast;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: highContrast ? (dark ? Colors.black : Colors.white) : null,
        gradient: highContrast
            ? null
            : LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: dark
                    ? const [
                        Color(0xFF070A12),
                        Color(0xFF101827),
                        Color(0xFF171022),
                      ]
                    : const [
                        Color(0xFFF8FAFC),
                        Color(0xFFEAF4FF),
                        Color(0xFFF8F1FF),
                      ],
              ),
      ),
      child: Stack(
        children: [
          if (!highContrast)
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      const Color(0xFF38BDF8).withValues(
                        alpha: dark ? 0.12 : 0.16,
                      ),
                      Colors.transparent,
                      const Color(0xFFA855F7).withValues(
                        alpha: dark ? 0.12 : 0.14,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (!highContrast)
            Positioned(
              top: 0,
              right: 0,
              bottom: 0,
              width: 140,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: [
                      const Color(0xFF8B5CF6).withValues(
                        alpha: dark ? 0.18 : 0.12,
                      ),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          child,
        ],
      ),
    );
  }
}

class GlassPanel extends StatelessWidget {
  const GlassPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.radius = 20,
    this.borderGradient,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Gradient? borderGradient;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final highContrast =
        AccessibilityScope.of(context).settings.highContrast;
    final fill = highContrast
        ? (dark ? Colors.black : Colors.white)
        : dark
            ? Colors.white.withValues(alpha: 0.08)
            : Colors.white.withValues(alpha: 0.64);

    if (highContrast) {
      return Container(
        padding: padding,
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(
            color: dark ? Colors.white : Colors.black,
            width: 1.4,
          ),
        ),
        child: child,
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          decoration: BoxDecoration(
            gradient: borderGradient ??
                LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withValues(alpha: dark ? 0.28 : 0.78),
                    const Color(0xFF38BDF8).withValues(alpha: 0.46),
                    const Color(0xFF8B5CF6).withValues(alpha: 0.42),
                  ],
                ),
            borderRadius: BorderRadius.circular(radius),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: dark ? 0.36 : 0.11),
                blurRadius: 34,
                offset: const Offset(0, 22),
              ),
            ],
          ),
          padding: const EdgeInsets.all(1),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(radius - 1),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

class PressableGlassPanel extends StatefulWidget {
  const PressableGlassPanel({
    super.key,
    required this.child,
    required this.onTap,
    this.padding = const EdgeInsets.all(18),
    this.radius = 18,
    this.semanticLabel,
  });

  final Widget child;
  final VoidCallback onTap;
  final EdgeInsetsGeometry padding;
  final double radius;
  final String? semanticLabel;

  @override
  State<PressableGlassPanel> createState() => _PressableGlassPanelState();
}

class _PressableGlassPanelState extends State<PressableGlassPanel> {
  bool _hovered = false;
  bool _pressed = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final active = _hovered || _focused;
    final scale = _pressed ? 0.985 : (active ? 1.015 : 1.0);
    final accessibility = AccessibilityScope.of(context).settings;

    return Semantics(
      button: true,
      label: accessibility.screenReaderLabels ? widget.semanticLabel : null,
      child: FocusableActionDetector(
        mouseCursor: SystemMouseCursors.click,
        onShowFocusHighlight: (focused) => setState(() => _focused = focused),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onTap();
              return null;
            },
          ),
        },
        child: MouseRegion(
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() {
            _hovered = false;
            _pressed = false;
          }),
          child: GestureDetector(
            onTap: widget.onTap,
            onTapDown: (_) => setState(() => _pressed = true),
            onTapCancel: () => setState(() => _pressed = false),
            onTapUp: (_) => setState(() => _pressed = false),
            child: AnimatedScale(
              scale: scale,
              duration: const Duration(milliseconds: 160),
              curve: Curves.easeOutCubic,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                child: GlassPanel(
                  padding: widget.padding,
                  radius: widget.radius,
                  borderGradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.white.withValues(alpha: active ? 0.84 : 0.42),
                      const Color(0xFF38BDF8)
                          .withValues(alpha: active ? 0.72 : 0.34),
                      const Color(0xFF8B5CF6)
                          .withValues(alpha: active ? 0.74 : 0.34),
                    ],
                  ),
                  child: widget.child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class GradientIconBox extends StatelessWidget {
  const GradientIconBox({super.key, required this.icon, this.size = 48});

  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    final highContrast =
        AccessibilityScope.of(context).settings.highContrast;
    final theme = Theme.of(context);

    if (highContrast) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: theme.colorScheme.primary,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Icon(
          icon,
          color: theme.colorScheme.onPrimary,
          size: size * 0.48,
        ),
      );
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF38BDF8), Color(0xFF6366F1), Color(0xFFA855F7)],
        ),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6366F1).withValues(alpha: 0.32),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Icon(icon, color: Colors.white, size: size * 0.48),
    );
  }
}
