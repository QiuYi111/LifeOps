import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';

class OAuth2Config {
  final String clientId;
  final String redirectUri;
  final String authUrl;
  final String tokenUrl;
  final List<String> scopes;

  OAuth2Config({
    required this.clientId,
    required this.redirectUri,
    required this.authUrl,
    required this.tokenUrl,
    required this.scopes,
  });
}

class OAuth2Token {
  final String accessToken;
  final String? refreshToken;
  final String? tokenType;
  final int? expiresIn;
  final DateTime receivedAt;

  OAuth2Token({
    required this.accessToken,
    this.refreshToken,
    this.tokenType,
    this.expiresIn,
    required this.receivedAt,
  });

  factory OAuth2Token.fromJson(Map<String, dynamic> json) {
    return OAuth2Token(
      accessToken: json['access_token'] as String,
      refreshToken: json['refresh_token'] as String?,
      tokenType: json['token_type'] as String?,
      expiresIn: json['expires_in'] as int?,
      receivedAt: DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'access_token': accessToken,
      'refresh_token': refreshToken,
      'token_type': tokenType,
      'expires_in': expiresIn,
      'received_at': receivedAt.toIso8601String(),
    };
  }

  bool get isExpired {
    if (expiresIn == null) return false;
    final expiryTime = receivedAt.add(Duration(seconds: expiresIn!));
    return DateTime.now().isAfter(expiryTime);
  }
}

class OAuth2Service {
  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  final Uuid _uuid = const Uuid();

  // Predefined OAuth2 configurations
  static final Map<String, OAuth2Config> _configs = {
    'google': OAuth2Config(
      clientId: 'YOUR_GOOGLE_CLIENT_ID', // Replace with actual client ID
      redirectUri: 'com.lifeops.lifeops.mobile:/oauth2callback',
      authUrl: 'https://accounts.google.com/o/oauth2/v2/auth',
      tokenUrl: 'https://oauth2.googleapis.com/token',
      scopes: [
        'https://www.googleapis.com/auth/calendar',
        'openid',
        'email',
      ],
    ),
    'outlook': OAuth2Config(
      clientId: 'YOUR_OUTLOOK_CLIENT_ID', // Replace with actual client ID
      redirectUri: 'com.lifeops.lifeops.mobile:/oauth2callback',
      authUrl: 'https://login.microsoftonline.com/common/oauth2/v2.0/authorize',
      tokenUrl: 'https://login.microsoftonline.com/common/oauth2/v2.0/token',
      scopes: [
        'https://outlook.office.com/Calendars.ReadWrite',
        'offline_access',
        'openid',
        'email',
      ],
    ),
  };

  // Generate authorization URL
  String generateAuthUrl(String provider, {String? state}) {
    final config = _configs[provider];
    if (config == null) {
      throw ArgumentError('Unknown provider: $provider');
    }

    state ??= _uuid.v4();

    final params = {
      'client_id': config.clientId,
      'redirect_uri': config.redirectUri,
      'scope': config.scopes.join(' '),
      'response_type': 'code',
      'state': state,
      'access_type': 'offline',
      'prompt': 'consent',
    };

    final queryString = params.entries
        .map((e) => '${e.key}=${Uri.encodeComponent(e.value)}')
        .join('&');

    return '${config.authUrl}?$queryString';
  }

  // Exchange authorization code for tokens
  Future<OAuth2Token> exchangeCodeForToken(
    String provider,
    String code,
  ) async {
    final config = _configs[provider];
    if (config == null) {
      throw ArgumentError('Unknown provider: $provider');
    }

    final response = await http.post(
      Uri.parse(config.tokenUrl),
      headers: {
        'Content-Type': 'application/x-www-form-urlencoded',
        'Accept': 'application/json',
      },
      body: {
        'client_id': config.clientId,
        'code': code,
        'redirect_uri': config.redirectUri,
        'grant_type': 'authorization_code',
      },
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to exchange code: ${response.body}');
    }

    final tokenData = json.decode(response.body) as Map<String, dynamic>;
    return OAuth2Token.fromJson(tokenData);
  }

  // Refresh access token
  Future<OAuth2Token> refreshToken(String provider) async {
    final config = _configs[provider];
    if (config == null) {
      throw ArgumentError('Unknown provider: $provider');
    }

    final storedToken = await getStoredToken(provider);
    if (storedToken?.refreshToken == null) {
      throw Exception('No refresh token available');
    }

    final response = await http.post(
      Uri.parse(config.tokenUrl),
      headers: {
        'Content-Type': 'application/x-www-form-urlencoded',
        'Accept': 'application/json',
      },
      body: {
        'client_id': config.clientId,
        'refresh_token': storedToken!.refreshToken,
        'grant_type': 'refresh_token',
      },
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to refresh token: ${response.body}');
    }

    final tokenData = json.decode(response.body) as Map<String, dynamic>;
    final newToken = OAuth2Token.fromJson(tokenData);

    // Store new token
    await storeToken(provider, newToken);

    return newToken;
  }

  // Store token securely
  Future<void> storeToken(String provider, OAuth2Token token) async {
    await _storage.write(
      key: 'oauth2_token_$provider',
      value: json.encode(token.toJson()),
    );
  }

  // Retrieve stored token
  Future<OAuth2Token?> getStoredToken(String provider) async {
    final tokenJson = await _storage.read(key: 'oauth2_token_$provider');
    if (tokenJson == null) return null;

    try {
      final tokenMap = json.decode(tokenJson) as Map<String, dynamic>;
      // Parse received_at
      final receivedAtStr = tokenMap['received_at'] as String?;
      final receivedAt = receivedAtStr != null
          ? DateTime.parse(receivedAtStr)
          : DateTime.now();

      return OAuth2Token(
        accessToken: tokenMap['access_token'] as String,
        refreshToken: tokenMap['refresh_token'] as String?,
        tokenType: tokenMap['token_type'] as String?,
        expiresIn: tokenMap['expires_in'] as int?,
        receivedAt: receivedAt,
      );
    } catch (e) {
      // If parsing fails, delete corrupted token
      await deleteToken(provider);
      return null;
    }
  }

  // Get valid access token (refresh if needed)
  Future<String?> getValidAccessToken(String provider) async {
    final token = await getStoredToken(provider);
    if (token == null) return null;

    if (token.isExpired) {
      try {
        final newToken = await refreshToken(provider);
        return newToken.accessToken;
      } catch (e) {
        debugPrint('Failed to refresh token: $e');
        await deleteToken(provider);
        return null;
      }
    }

    return token.accessToken;
  }

  // Delete stored token
  Future<void> deleteToken(String provider) async {
    await _storage.delete(key: 'oauth2_token_$provider');
  }

  // Check if user is authenticated
  Future<bool> isAuthenticated(String provider) async {
    final token = await getStoredToken(provider);
    return token != null && !token!.isExpired;
  }

  // Logout
  Future<void> logout(String provider) async {
    await deleteToken(provider);
  }

  // Update client ID (for production builds)
  void updateClientId(String provider, String clientId) {
    if (_configs[provider] != null) {
      _configs[provider] = OAuth2Config(
        clientId: clientId,
        redirectUri: _configs[provider]!.redirectUri,
        authUrl: _configs[provider]!.authUrl,
        tokenUrl: _configs[provider]!.tokenUrl,
        scopes: _configs[provider]!.scopes,
      );
    }
  }
}
