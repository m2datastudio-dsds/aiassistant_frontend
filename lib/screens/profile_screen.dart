import 'package:flutter/material.dart';

import '../accessibility/accessibility_controller.dart';
import '../net/api_client.dart';
import '../net/auth_api.dart';
import '../ui/premium_surface.dart';
import 'login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _auth = AuthApi();
  late final Future<UserProfile> _profileFuture = _auth.me();

  Future<void> _logout() async {
    await _auth.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  Future<void> _openAccessibilitySettings() async {
    final controller = AccessibilityScope.of(context);
    var draft = controller.settings;

    final saved = await showDialog<AccessibilitySettings>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('Accessibility mode'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SwitchListTile(
                    value: draft.screenReaderLabels,
                    onChanged: (value) {
                      setDialogState(() {
                        draft = draft.copyWith(screenReaderLabels: value);
                      });
                    },
                    secondary: const Icon(Icons.record_voice_over_outlined),
                    title: const Text('Screen reader support'),
                    subtitle: const Text('Adds clearer labels to buttons and actions.'),
                  ),
                  SwitchListTile(
                    value: draft.largeText,
                    onChanged: (value) {
                      setDialogState(() {
                        draft = draft.copyWith(largeText: value);
                      });
                    },
                    secondary: const Icon(Icons.format_size_outlined),
                    title: const Text('Large text'),
                    subtitle: const Text('Increases app text size.'),
                  ),
                  SwitchListTile(
                    value: draft.highContrast,
                    onChanged: (value) {
                      setDialogState(() {
                        draft = draft.copyWith(highContrast: value);
                      });
                    },
                    secondary: const Icon(Icons.contrast_outlined),
                    title: const Text('High contrast'),
                    subtitle: const Text('Uses stronger borders and colors.'),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(draft),
                child: const Text('Save'),
              ),
            ],
          );
        },
      ),
    );

    if (saved == null) return;
    await controller.update(saved);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Accessibility settings saved')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF070D1A),
      appBar: AppBar(
        title: const Text('Profile'),
        backgroundColor: const Color(0xFF070D1A),
        foregroundColor: Colors.white,
      ),
      body: PremiumBackground(
        child: SafeArea(
          child: FutureBuilder<UserProfile>(
            future: _profileFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                final message = snapshot.error is ApiException
                    ? (snapshot.error as ApiException).message
                    : 'Failed to load profile';
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(message, textAlign: TextAlign.center),
                  ),
                );
              }

              final profile = snapshot.data!;
              final displayName = (profile.fullName?.trim().isNotEmpty ?? false)
                  ? profile.fullName!.trim()
                  : profile.email;
              final initials = _initials(displayName);

              return ListView(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 30),
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFF101827),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: const Color(0xFF263552)),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 34,
                          backgroundColor: const Color(0xFF5B5CF6),
                          child: Text(
                            initials,
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                displayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleLarge
                                    ?.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w900,
                                    ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                profile.email,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(0xFF7D8494),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  _ProfileInfoTile(
                    icon: Icons.apartment_outlined,
                    title: 'Organization',
                    value: profile.organizationName ?? 'No organization',
                  ),
                  _ProfileInfoTile(
                    icon: Icons.admin_panel_settings_outlined,
                    title: 'Role',
                    value: profile.organizationRole ?? 'Member',
                  ),
                  _ProfileInfoTile(
                    icon: Icons.calendar_today_outlined,
                    title: 'Member since',
                    value:
                        '${profile.createdAt.day}/${profile.createdAt.month}/${profile.createdAt.year}',
                  ),
                  const SizedBox(height: 18),
                  _ProfileActionTile(
                    icon: Icons.accessibility_new_outlined,
                    title: 'Accessibility mode',
                    subtitle: 'Screen reader labels, large text, contrast',
                    onTap: _openAccessibilitySettings,
                  ),
                  _ProfileActionTile(
                    icon: Icons.logout,
                    title: 'Logout',
                    subtitle: 'Sign out from this device',
                    destructive: true,
                    onTap: _logout,
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  String _initials(String value) {
    final parts = value.trim().split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return value.trim().isEmpty ? 'AI' : value.trim()[0].toUpperCase();
  }
}

class _ProfileInfoTile extends StatelessWidget {
  const _ProfileInfoTile({
    required this.icon,
    required this.title,
    required this.value,
  });

  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return _ProfileTileShell(
      icon: icon,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Color(0xFF7D8494),
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: Color(0xFFE8EDF7),
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileActionTile extends StatelessWidget {
  const _ProfileActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.destructive = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final color = destructive ? const Color(0xFFFF6B6B) : const Color(0xFFE8EDF7);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: _ProfileTileShell(
          icon: icon,
          iconColor: color,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: Color(0xFF7D8494),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: color),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileTileShell extends StatelessWidget {
  const _ProfileTileShell({
    required this.icon,
    required this.child,
    this.iconColor = const Color(0xFF4B88FF),
  });

  final IconData icon;
  final Widget child;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF101827),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF263552)),
      ),
      child: Row(
        children: [
          Icon(icon, color: iconColor),
          const SizedBox(width: 14),
          Expanded(child: child),
        ],
      ),
    );
  }
}
