import 'package:shared_preferences/shared_preferences.dart';

class TokenStore {
  static const _kAccessTokenKey = 'access_token';
  static const _kRefreshTokenKey = 'refresh_token';
  static const _kOrganizationIdKey = 'organization_id';

  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
    String? organizationId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kAccessTokenKey, accessToken);
    await prefs.setString(_kRefreshTokenKey, refreshToken);
    if (organizationId != null && organizationId.isNotEmpty) {
      await prefs.setString(_kOrganizationIdKey, organizationId);
    }
  }

  Future<void> saveAccessToken(String accessToken) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kAccessTokenKey, accessToken);
  }

  Future<void> saveOrganizationId(String organizationId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kOrganizationIdKey, organizationId);
  }

  Future<String?> readAccessToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kAccessTokenKey);
  }

  Future<String?> readRefreshToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kRefreshTokenKey);
  }

  Future<String?> readOrganizationId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kOrganizationIdKey);
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kAccessTokenKey);
    await prefs.remove(_kRefreshTokenKey);
    await prefs.remove(_kOrganizationIdKey);
  }
}

