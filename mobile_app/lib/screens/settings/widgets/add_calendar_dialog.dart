import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../providers/calendar_provider.dart';
import '../../../services/oauth2_handler.dart';

class AddCalendarDialog extends ConsumerStatefulWidget {
  const AddCalendarDialog({super.key});

  @override
  ConsumerState<AddCalendarDialog> createState() => _AddCalendarDialogState();
}

class _AddCalendarDialogState extends ConsumerState<AddCalendarDialog> {
  CalDAVProvider? _selectedProvider;
  final _serverUrlController = TextEditingController();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _displayNameController = TextEditingController();
  bool _isLoading = false;
  bool _isOAuthFlow = false;

  @override
  Widget build(BuildContext context) {
    final providers = ref.watch(caldavProvidersProvider);
    final authStatus = ref.watch(oauth2AuthProvider);

    return AlertDialog(
      title: const Text('Add Calendar'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Select Provider:'),
            const SizedBox(height: 12),
            ...providers.map((provider) {
              final isAuthenticated = authStatus[provider.id] ?? false;
              return RadioListTile<CalDAVProvider>(
                title: Row(
                  children: [
                    Text(provider.icon, style: const TextStyle(fontSize: 24)),
                    const SizedBox(width: 12),
                    Expanded(child: Text(provider.name)),
                    if (isAuthenticated)
                      const Icon(Icons.check_circle, color: Colors.green, size: 20),
                  ],
                ),
                subtitle: Text(
                  provider.authType == CalDAVAuthType.oauth2
                      ? 'OAuth2 ${isAuthenticated ? "- Connected" : ""}'
                      : 'Basic Auth',
                ),
                value: provider,
                groupValue: _selectedProvider,
                onChanged: (value) {
                  setState(() {
                    _selectedProvider = value;
                    if (value!.authType == CalDAVAuthType.basic) {
                      // Pre-fill server URL for known providers
                      _serverUrlController.text = value.discoveryUrl;
                    }
                  });
                },
              );
            }),
            if (_selectedProvider != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _selectedProvider!.instructions,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // Display name
              TextField(
                controller: _displayNameController,
                decoration: const InputDecoration(
                  labelText: 'Display Name',
                  hintText: 'My Calendar',
                  prefixIcon: Icon(Icons.edit),
                ),
              ),
              // OAuth2 flow
              if (_selectedProvider!.authType == CalDAVAuthType.oauth2) ...[
                const SizedBox(height: 16),
                if (_isOAuthFlow)
                  const Center(child: CircularProgressIndicator())
                else
                  OAuth2Button(
                    provider: _selectedProvider!.id,
                    label: _selectedProvider!.name,
                    icon: _selectedProvider!.icon,
                    onSuccess: () {
                      Navigator.pop(context);
                    },
                  ),
              ],
              // Basic auth fields
              if (_selectedProvider!.authType == CalDAVAuthType.basic) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: _serverUrlController,
                  decoration: InputDecoration(
                    labelText: 'Server URL',
                    hintText: _selectedProvider!.discoveryUrl,
                    prefixIcon: const Icon(Icons.link),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _usernameController,
                  decoration: InputDecoration(
                    labelText: 'Username',
                    hintText: _selectedProvider!.usernameHint,
                    prefixIcon: const Icon(Icons.person),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _passwordController,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    hintText: _selectedProvider!.passwordHint,
                    prefixIcon: const Icon(Icons.lock),
                  ),
                  obscureText: true,
                ),
              ],
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: (_isLoading || _isOAuthFlow) ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        // Only show Connect button for basic auth
        if (_selectedProvider?.authType == CalDAVAuthType.basic)
          FilledButton(
            onPressed: _isLoading ? null : () => _addCalendar(context),
            child: _isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Connect'),
          ),
      ],
    );
  }

  Future<void> _addCalendar(BuildContext context) async {
    setState(() {
      _isLoading = true;
    });

    try {
      final provider = _selectedProvider!;

      // Basic auth - add calendar directly
      if (_serverUrlController.text.isEmpty ||
          _usernameController.text.isEmpty ||
          _passwordController.text.isEmpty) {
        throw Exception('Please fill in all fields');
      }

      await ref.read(calendarNotifierProvider.notifier).addCalendar(
            name: provider.id,
            provider: provider.id,
            caldavUrl: _serverUrlController.text,
            username: _usernameController.text,
            accessToken: _passwordController.text, // Store as token for now
          );

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${provider.name} calendar added'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to add calendar: $e'),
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

  @override
  void dispose() {
    _serverUrlController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _displayNameController.dispose();
    super.dispose();
  }
}
