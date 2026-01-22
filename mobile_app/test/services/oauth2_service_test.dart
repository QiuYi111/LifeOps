import 'package:flutter_test/flutter_test.dart';
import 'package:lifeops/services/oauth2_service.dart';
import 'package:lifeops/models/database.dart';

void main() {
  group('OAuth2Service', () {
    late OAuth2Service oauth2Service;

    setUp(() {
      oauth2Service = OAuth2Service();
    });

    test('should have Google OAuth config', () {
      final config = oauth2Service.getConfig('google');

      expect(config, isNotNull);
      expect(config!.provider, 'Google');
      expect(config.authEndpoint, contains('accounts.google.com'));
      expect(config.tokenEndpoint, contains('oauth2.googleapis.com'));
    });

    test('should have Microsoft OAuth config', () {
      final config = oauth2Service.getConfig('microsoft');

      expect(config, isNotNull);
      expect(config!.provider, 'Microsoft');
      expect(config.authEndpoint, contains('login.microsoftonline.com'));
      expect(config.tokenEndpoint, contains('login.microsoftonline.com'));
    });

    test('should return null for unknown provider', () {
      final config = oauth2Service.getConfig('unknown');

      expect(config, isNull);
    });

    test('should generate correct authorization URL for Google', () {
      final config = oauth2Service.getConfig('google')!;
      final authUrl = oauth2Service.getAuthorizationUrl(config);

      expect(authUrl, contains('accounts.google.com'));
      expect(authUrl, contains('response_type=code'));
      expect(authUrl, contains('scope=https://www.googleapis.com/auth/calendar'));
    });

    test('should generate correct authorization URL for Microsoft', () {
      final config = oauth2Service.getConfig('microsoft')!;
      final authUrl = oauth2Service.getAuthorizationUrl(config);

      expect(authUrl, contains('login.microsoftonline.com'));
      expect(authUrl, contains('response_type=code'));
      expect(authUrl, contains('scope=openid profile offline_access'));
    });

    test('should parse token response correctly', () {
      const response = '''
{
  "access_token": "test_access_token",
  "refresh_token": "test_refresh_token",
  "expires_in": 3600,
  "token_type": "Bearer"
}
''';

      final tokenData = oauth2Service.parseTokenResponse(response);

      expect(tokenData['access_token'], 'test_access_token');
      expect(tokenData['refresh_token'], 'test_refresh_token');
      expect(tokenData['expires_in'], 3600);
      expect(tokenData['token_type'], 'Bearer');
    });

    test('should calculate token expiry time correctly', () {
      final expiresIn = 3600;
      final expiresAt = oauth2Service.calculateExpiresAt(expiresIn);

      final now = DateTime.now();
      final difference = expiresAt.difference(now);

      // Should be approximately 1 hour from now (within 5 seconds tolerance)
      expect(difference.inSeconds, greaterThan(3595));
      expect(difference.inSeconds, lessThan(3605));
    });
  });

  group('OAuth2Token', () {
    test('should create OAuth2Token from JSON', () {
      final json = {
        'accessToken': 'test_access',
        'refreshToken': 'test_refresh',
        'expiresAt': '2025-01-22T12:00:00Z',
        'provider': 'google',
      };

      final token = OAuth2Token.fromJson(json);

      expect(token.accessToken, 'test_access');
      expect(token.refreshToken, 'test_refresh');
      expect(token.provider, 'google');
    });

    test('should serialize OAuth2Token to JSON', () {
      final token = OAuth2Token(
        accessToken: 'test_access',
        refreshToken: 'test_refresh',
        expiresAt: DateTime.parse('2025-01-22T12:00:00Z'),
        provider: 'google',
      );

      final json = token.toJson();

      expect(json['accessToken'], 'test_access');
      expect(json['refreshToken'], 'test_refresh');
      expect(json['provider'], 'google');
    });

    test('should check if token is expired', () {
      final expiredToken = OAuth2Token(
        accessToken: 'test_access',
        refreshToken: 'test_refresh',
        expiresAt: DateTime.now().subtract(const Duration(hours: 1)),
        provider: 'google',
      );

      expect(expiredToken.isExpired(), isTrue);
    });

    test('should check if token is valid', () {
      final validToken = OAuth2Token(
        accessToken: 'test_access',
        refreshToken: 'test_refresh',
        expiresAt: DateTime.now().add(const Duration(hours: 1)),
        provider: 'google',
      );

      expect(validToken.isExpired(), isFalse);
    });
  });
}
