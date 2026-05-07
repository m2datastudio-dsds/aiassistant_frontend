import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'token_store.dart';

class OnboardingProfile {
  OnboardingProfile({
    required this.role,
    required this.primaryGoal,
    required this.experienceLevel,
    required this.priorities,
  });

  final String role;
  final String primaryGoal;
  final String experienceLevel;
  final List<String> priorities;

  Map<String, dynamic> toJson() => {
        'role': role,
        'primaryGoal': primaryGoal,
        'experienceLevel': experienceLevel,
        'priorities': priorities,
      };

  factory OnboardingProfile.fromJson(Map<String, dynamic> json) {
    return OnboardingProfile(
      role: json['role']?.toString() ?? '',
      primaryGoal: json['primaryGoal']?.toString() ?? '',
      experienceLevel: json['experienceLevel']?.toString() ?? 'beginner',
      priorities: (json['priorities'] as List? ?? const [])
          .map((item) => item.toString())
          .where((item) => item.isNotEmpty)
          .toList(),
    );
  }
}

class OnboardingStore {
  static const _completedKeyPrefix = 'onboarding_completed_v1_';
  static const _profileKeyPrefix = 'onboarding_profile_v1_';

  OnboardingStore({TokenStore? tokenStore})
      : _tokenStore = tokenStore ?? TokenStore();

  final TokenStore _tokenStore;

  Future<String> _suffix() async {
    final orgId = await _tokenStore.readOrganizationId();
    if (orgId != null && orgId.isNotEmpty) {
      return orgId;
    }

    final accessToken = await _tokenStore.readAccessToken();
    if (accessToken != null && accessToken.isNotEmpty) {
      return accessToken.hashCode.toString();
    }

    return 'guest';
  }

  Future<String> _completedKey() async => '$_completedKeyPrefix${await _suffix()}';

  Future<String> _profileKey() async => '$_profileKeyPrefix${await _suffix()}';

  Future<bool> isCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(await _completedKey()) ?? false;
  }

  Future<void> markCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(await _completedKey(), true);
  }

  Future<void> saveProfile(OnboardingProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(await _profileKey(), jsonEncode(profile.toJson()));
    await prefs.setBool(await _completedKey(), true);
  }

  Future<OnboardingProfile?> loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(await _profileKey());
    if (raw == null || raw.isEmpty) return null;

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      return OnboardingProfile.fromJson(decoded);
    } catch (_) {
      return null;
    }
  }
}
