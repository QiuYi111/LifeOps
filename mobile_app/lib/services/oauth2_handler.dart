import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'dart:convert';
import 'oauth2_service.dart';

class OAuth2Result {
  final bool success;
  final String? accessToken;
  final String? refreshToken;
  final String? error;

  OAuth2Result({
    required this.success,
    this.accessToken,
    this.refreshToken,
    this.error,
  });
}

class OAuth2Handler {
  final OAuth2Service _oauth2Service = OAuth2Service();

  /// Authenticate with OAuth2 provider using WebView
  Future<OAuth2Result> authenticate(
    String provider, {
    required BuildContext context,
  }) async {
    try {
      // Generate state for CSRF protection
      final state = DateTime.now().millisecondsSinceEpoch.toString();

      // Generate authorization URL
      final authUrl = _oauth2Service.generateAuthUrl(provider, state: state);

      // Show WebView dialog for OAuth flow
      final result = await Navigator.push<OAuth2Result>(
        context,
        MaterialPageRoute(
          builder: (context) => OAuth2WebView(
            authUrl: authUrl,
            redirectUri: 'com.lifeops.lifeops.mobile:/oauth2callback',
            expectedState: state,
          ),
        ),
      );

      return result ??
          OAuth2Result(
            success: false,
            error: 'Authentication was cancelled',
          );
    } catch (e) {
      return OAuth2Result(
        success: false,
        error: e.toString(),
      );
    }
  }

  /// Get valid access token (refreshes if needed)
  Future<String?> getAccessToken(String provider) async {
    return await _oauth2Service.getValidAccessToken(provider);
  }

  /// Check if authenticated
  Future<bool> isAuthenticated(String provider) async {
    return await _oauth2Service.isAuthenticated(provider);
  }

  /// Logout
  Future<void> logout(String provider) async {
    await _oauth2Service.logout(provider);
  }

  /// Store token manually (for testing or custom flows)
  Future<void> storeToken(
    String provider,
    String accessToken,
    String? refreshToken,
  ) async {
    final token = OAuth2Token(
      accessToken: accessToken,
      refreshToken: refreshToken,
      receivedAt: DateTime.now(),
    );
    await _oauth2Service.storeToken(provider, token);
  }
}

// WebView widget for OAuth2 flow
class OAuth2WebView extends StatefulWidget {
  final String authUrl;
  final String redirectUri;
  final String expectedState;

  const OAuth2WebView({
    super.key,
    required this.authUrl,
    required this.redirectUri,
    required this.expectedState,
  });

  @override
  State<OAuth2WebView> createState() => _OAuth2WebViewState();
}

class _OAuth2WebViewState extends State<OAuth2WebView> {
  bool _isLoading = true;
  String? _error;
  final WebViewController _controller = WebViewController();

  @override
  void initState() {
    super.initState();
    _initWebView();
  }

  void _initWebView() {
    _controller
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (String url) {
            setState(() {
              _isLoading = true;
            });
          },
          onPageFinished: (String url) {
            setState(() {
              _isLoading = false;
            });
          },
          onNavigationRequest: (NavigationRequest request) {
            // Check if this is the callback URL
            if (request.url.startsWith(widget.redirectUri)) {
              _handleCallback(request.url);
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
          onWebResourceError: (WebResourceError error) {
            setState(() {
              _error = error.description;
            });
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.authUrl));
  }

  void _handleCallback(String callbackUrl) {
    try {
      final uri = Uri.parse(callbackUrl);

      // Check for errors
      final error = uri.queryParameters['error'];
      if (error != null) {
        Navigator.pop(
          context,
          OAuth2Result(
            success: false,
            error: error,
          ),
        );
        return;
      }

      // Check state parameter
      final state = uri.queryParameters['state'];
      if (state != widget.expectedState) {
        Navigator.pop(
          context,
          OAuth2Result(
            success: false,
            error: 'Invalid state parameter - possible CSRF attack',
          ),
        );
        return;
      }

      // Extract authorization code
      final code = uri.queryParameters['code'];
      if (code == null) {
        Navigator.pop(
          context,
          OAuth2Result(
            success: false,
            error: 'No authorization code in callback',
          ),
        );
        return;
      }

      // Exchange code for tokens (this would need to be done by the caller)
      Navigator.pop(
        context,
        OAuth2Result(
          success: true,
          accessToken: code, // Temporary: passing code as accessToken
        ),
      );
    } catch (e) {
      Navigator.pop(
        context,
        OAuth2Result(
          success: false,
          error: 'Failed to parse callback: $e',
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Connect Calendar'),
        actions: [
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.pop(
              context,
              OAuth2Result(
                success: false,
                error: 'Cancelled by user',
              ),
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_isLoading)
            const Center(
              child: CircularProgressIndicator(),
            ),
          if (_error != null)
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 48, color: Colors.red),
                  const SizedBox(height: 16),
                  Text('Error: $_error'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      setState(() {
                        _error = null;
                        _isLoading = true;
                      });
                      _controller.loadRequest(Uri.parse(widget.authUrl));
                    },
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// Riverpod provider for OAuth2 handler
final oauth2HandlerProvider = Provider<OAuth2Handler>((ref) {
  return OAuth2Handler();
});

// Provider for authentication state
final oauth2AuthProvider =
    StateNotifierProvider<OAuth2AuthNotifier, Map<String, bool>>((ref) {
  final handler = ref.watch(oauth2HandlerProvider);
  return OAuth2AuthNotifier(handler);
});

class OAuth2AuthNotifier extends StateNotifier<Map<String, bool>> {
  final OAuth2Handler _handler;

  OAuth2AuthNotifier(this._handler) : super({});

  /// Check authentication status for all providers
  Future<void> checkAuthStatus(List<String> providers) async {
    final Map<String, bool> authStatus = {};

    for (final provider in providers) {
      final isAuthenticated = await _handler.isAuthenticated(provider);
      authStatus[provider] = isAuthenticated;
    }

    state = authStatus;
  }

  /// Authenticate with provider
  Future<OAuth2Result> authenticate(String provider, BuildContext context) async {
    final result = await _handler.authenticate(provider, context: context);

    if (result.success) {
      // Update auth status
      state = {...state, provider: true};
    }

    return result;
  }

  /// Logout from provider
  Future<void> logout(String provider) async {
    await _handler.logout(provider);

    // Update auth status
    state = {...state}..remove(provider);
  }
}

// Helper widget for OAuth2 authentication
class OAuth2Button extends ConsumerStatefulWidget {
  final String provider;
  final String label;
  final String icon;
  final VoidCallback? onSuccess;
  final VoidCallback? onError;

  const OAuth2Button({
    super.key,
    required this.provider,
    required this.label,
    required this.icon,
    this.onSuccess,
    this.onError,
  });

  @override
  ConsumerState<OAuth2Button> createState() => _OAuth2ButtonState();
}

class _OAuth2ButtonState extends ConsumerState<OAuth2Button> {
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    final authStatus = ref.watch(oauth2AuthProvider);
    final isAuthenticated = authStatus[widget.provider] ?? false;

    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: _isLoading
            ? null
            : () => _handleAuthentication(context, isAuthenticated),
        icon: _isLoading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Text(
                widget.icon,
                style: const TextStyle(fontSize: 20),
              ),
        label: Text(
          isAuthenticated
              ? 'Connected to ${widget.label}'
              : 'Connect ${widget.label}',
        ),
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 16),
          backgroundColor: isAuthenticated
              ? Colors.green
              : Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  }

  Future<void> _handleAuthentication(
    BuildContext context,
    bool isAuthenticated,
  ) async {
    if (isAuthenticated) {
      // Already authenticated, show disconnect dialog
      final shouldDisconnect = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Disconnect ${widget.label}?'),
          content: const Text(
            'This will remove access to your calendar. You can reconnect at any time.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              child: const Text('Disconnect'),
            ),
          ],
        ),
      );

      if (shouldDisconnect == true && mounted) {
        setState(() {
          _isLoading = true;
        });

        try {
          await ref.read(oauth2AuthProvider.notifier).logout(widget.provider);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Disconnected from ${widget.label}'),
              ),
            );
          }
        } catch (e) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Failed to disconnect: $e'),
                backgroundColor: Colors.red,
              ),
            );
          }
        } finally {
          if (mounted) {
            setState(() {
              _isLoading = false;
            });
          }
        }
      }
    } else {
      // Authenticate
      setState(() {
        _isLoading = true;
      });

      try {
        final result = await ref
            .read(oauth2AuthProvider.notifier)
            .authenticate(widget.provider, context);

        if (mounted) {
          if (result.success) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Connected successfully!'),
                backgroundColor: Colors.green,
              ),
            );
            widget.onSuccess?.call();
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Failed to connect: ${result.error}'),
                backgroundColor: Colors.red,
              ),
            );
            widget.onError?.call();
          }
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Authentication error: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      } finally {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      }
    }
  }
}
