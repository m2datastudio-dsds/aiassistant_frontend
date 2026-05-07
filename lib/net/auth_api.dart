import '../storage/token_store.dart';
import 'api_client.dart';

class UserProfile {
  UserProfile({
    required this.id,
    required this.email,
    this.fullName,
    this.organizationName,
    this.organizationRole,
    required this.createdAt,
  });

  final String id;
  final String email;
  final String? fullName;
  final String? organizationName;
  final String? organizationRole;
  final DateTime createdAt;

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final user = (json['user'] as Map? ?? const {}).cast<String, dynamic>();
    final organization =
        (json['organization'] as Map? ?? const {}).cast<String, dynamic>();

    return UserProfile(
      id: user['id']?.toString() ?? '',
      email: user['email']?.toString() ?? '',
      fullName: user['fullName']?.toString(),
      organizationName: organization['name']?.toString(),
      organizationRole: organization['role']?.toString(),
      createdAt: DateTime.tryParse(user['createdAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

class AuthApi {
  AuthApi({ApiClient? client, TokenStore? tokenStore})
      : _tokenStore = tokenStore ?? TokenStore(),
        _client = client ?? ApiClient(tokenStore: tokenStore);

  final TokenStore _tokenStore;
  final ApiClient _client;

  Future<void> _storeAuthPayload(Map<String, dynamic> data) async {
    final accessToken = data['accessToken']?.toString() ?? '';
    final refreshToken = data['refreshToken']?.toString() ?? '';
    if (accessToken.isEmpty || refreshToken.isEmpty) {
      throw ApiException(500, 'Missing auth tokens in response');
    }
    final org = data['organization'];
    final orgId = org is Map ? org['id']?.toString() : null;
    await _tokenStore.saveTokens(
      accessToken: accessToken,
      refreshToken: refreshToken,
      organizationId: orgId,
    );
  }

  Future<void> register({
    required String email,
    required String password,
    required String organizationName,
    String? fullName,
  }) async {
    final data = await _client.post(
      '/auth/register',
      {
        'email': email,
        'password': password,
        'organizationName': organizationName,
        if (fullName != null && fullName.trim().isNotEmpty) 'fullName': fullName.trim(),
      },
      auth: false,
    );
    await _storeAuthPayload(data);
  }

  Future<void> login({required String email, required String password}) async {
    final data = await _client.post(
      '/auth/login',
      {'email': email, 'password': password},
      auth: false,
    );
    await _storeAuthPayload(data);
  }

  Future<void> refreshSession() async {
    final refreshToken = await _tokenStore.readRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) throw ApiException(401, 'Missing refresh token');
    final data = await _client.post('/auth/refresh', {'refreshToken': refreshToken}, auth: false);
    await _storeAuthPayload(data);
  }

  Future<void> switchOrganization(String organizationId) async {
    final data = await _client.post('/auth/switch-organization', {'organizationId': organizationId});
    final accessToken = data['accessToken']?.toString() ?? '';
    if (accessToken.isEmpty) throw ApiException(500, 'Missing access token');
    await _tokenStore.saveAccessToken(accessToken);
    await _tokenStore.saveOrganizationId(organizationId);
  }

  Future<UserProfile> me() async {
    final data = await _client.get('/auth/me');
    return UserProfile.fromJson(data);
  }

  Future<void> logout() async {
    final refreshToken = await _tokenStore.readRefreshToken();
    if (refreshToken != null && refreshToken.isNotEmpty) {
      await _client.post('/auth/logout', {'refreshToken': refreshToken}, auth: false);
    }
    await _tokenStore.clear();
  }

  Future<bool> hasToken() async {
    final t = await _tokenStore.readAccessToken();
    return t != null && t.isNotEmpty;
  }
}

