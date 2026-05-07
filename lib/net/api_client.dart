import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config.dart';
import '../storage/token_store.dart';

class ApiException implements Exception {
  final int status;
  final String message;
  ApiException(this.status, this.message);
  @override
  String toString() => 'ApiException($status): $message';
}

class ApiClient {
  ApiClient({TokenStore? tokenStore}) : _tokenStore = tokenStore ?? TokenStore();

  final TokenStore _tokenStore;

  Uri _url(String path) => Uri.parse('${AppConfig.apiBaseUrl}$path');

  Future<Map<String, String>> _headers({bool auth = true}) async {
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (auth) {
      final token = await _tokenStore.readAccessToken();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }
    return headers;
  }

  Future<Map<String, dynamic>> post(String path, Map<String, dynamic> body, {bool auth = true}) async {
    var resp = await _send(() async {
      return http.post(
        _url(path),
        headers: await _headers(auth: auth),
        body: jsonEncode(body),
      );
    });
    if (auth && resp.statusCode == 401) {
      final refreshed = await _tryRefresh();
      if (refreshed) {
        resp = await _send(() async {
          return http.post(
            _url(path),
            headers: await _headers(auth: auth),
            body: jsonEncode(body),
          );
        });
      }
    }
    return _decode(resp);
  }

  Future<Map<String, dynamic>> put(String path, Map<String, dynamic> body, {bool auth = true}) async {
    var resp = await _send(() async {
      return http.put(
        _url(path),
        headers: await _headers(auth: auth),
        body: jsonEncode(body),
      );
    });
    if (auth && resp.statusCode == 401) {
      final refreshed = await _tryRefresh();
      if (refreshed) {
        resp = await _send(() async {
          return http.put(
            _url(path),
            headers: await _headers(auth: auth),
            body: jsonEncode(body),
          );
        });
      }
    }
    return _decode(resp);
  }

  Future<Map<String, dynamic>> get(String path, {bool auth = true}) async {
    var resp = await _send(() async {
      return http.get(_url(path), headers: await _headers(auth: auth));
    });
    if (auth && resp.statusCode == 401) {
      final refreshed = await _tryRefresh();
      if (refreshed) {
        resp = await _send(() async {
          return http.get(_url(path), headers: await _headers(auth: auth));
        });
      }
    }
    return _decode(resp);
  }

  Future<Map<String, dynamic>> delete(String path, {bool auth = true}) async {
    var resp = await _send(() async {
      return http.delete(_url(path), headers: await _headers(auth: auth));
    });
    if (auth && resp.statusCode == 401) {
      final refreshed = await _tryRefresh();
      if (refreshed) {
        resp = await _send(() async {
          return http.delete(_url(path), headers: await _headers(auth: auth));
        });
      }
    }
    return _decode(resp);
  }

  Future<http.Response> _send(Future<http.Response> Function() request) async {
    try {
      return await request().timeout(const Duration(seconds: 20));
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(
        0,
        'Cannot reach API at ${AppConfig.apiBaseUrl}: $e\n${AppConfig.apiBaseUrlHint}',
      );
    }
  }

  Future<bool> _tryRefresh() async {
    final refreshToken = await _tokenStore.readRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) return false;
    try {
      final resp = await http.post(
        _url('/auth/refresh'),
        headers: const {'Content-Type': 'application/json'},
        body: jsonEncode({'refreshToken': refreshToken}),
      );
      final data = _decode(resp);
      final accessToken = data['accessToken']?.toString() ?? '';
      final nextRefreshToken = data['refreshToken']?.toString() ?? '';
      if (accessToken.isEmpty || nextRefreshToken.isEmpty) return false;
      final org = data['organization'];
      final orgId = org is Map ? org['id']?.toString() : null;
      await _tokenStore.saveTokens(
        accessToken: accessToken,
        refreshToken: nextRefreshToken,
        organizationId: orgId,
      );
      return true;
    } catch (_) {
      await _tokenStore.clear();
      return false;
    }
  }

  Map<String, dynamic> _decode(http.Response resp) {
    dynamic jsonBody;
    try {
      jsonBody = resp.body.isEmpty ? null : jsonDecode(resp.body);
    } catch (_) {
      throw ApiException(resp.statusCode, 'Invalid server response');
    }
    if (resp.statusCode >= 200 && resp.statusCode < 300) {
      return (jsonBody as Map?)?.cast<String, dynamic>() ?? <String, dynamic>{};
    }
    final msg = (jsonBody is Map && jsonBody['error'] is Map)
        ? (jsonBody['error']['message']?.toString() ?? 'Request failed')
        : 'Request failed';
    throw ApiException(resp.statusCode, msg);
  }
}

