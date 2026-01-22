import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/calendar_provider.dart';
import '../../models/database.dart';
import 'widgets/add_calendar_dialog.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final calendarsAsync = ref.watch(calendarNotifierProvider);
    final syncStatus = ref.watch(syncStateProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: ListView(
        children: [
          _buildSectionHeader('Calendars'),
          calendarsAsync.when(
            data: (calendars) {
              if (calendars.isEmpty) {
                return _buildEmptyState(context);
              }
              return Column(
                children: calendars.map((calendar) {
                  return _buildCalendarCard(
                    context,
                    ref,
                    calendar,
                    syncStatus,
                  );
                }).toList(),
              );
            },
            loading: () => const Center(
              child: CircularProgressIndicator(),
            ),
            error: (err, stack) => _buildErrorCard(err.toString()),
          ),
          _buildAddCalendarButton(context, ref),
          const Divider(height: 32),
          _buildSectionHeader('Sync'),
          _buildSyncStatusCard(syncStatus),
          _buildSyncAllButton(context, ref, syncStatus),
          const Divider(height: 32),
          _buildSectionHeader('About'),
          _buildAboutCard(context),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: Colors.grey,
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(
            Icons.calendar_today_outlined,
            size: 48,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 16),
          Text(
            'No calendars connected',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(
            'Add a calendar to sync your tasks across devices',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorCard(String error) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: Colors.red.shade700),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Error: $error',
              style: TextStyle(color: Colors.red.shade700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCalendarCard(
    BuildContext context,
    WidgetRef ref,
    Calendar calendar,
    SyncStatus syncStatus,
  ) {
    final providerInfo = ref.read(caldavProvidersProvider).firstWhere(
          (p) => p.id == calendar.provider,
          orElse: () => CalDAVProvider(
            id: 'unknown',
            name: calendar.provider,
            icon: '📅',
            authType: CalDAVAuthType.basic,
            discoveryUrl: '',
            instructions: '',
          ),
        );

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        leading: Text(
          providerInfo.icon,
          style: const TextStyle(fontSize: 32),
        ),
        title: Text(
          calendar.displayName ?? calendar.name,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(providerInfo.name),
            if (calendar.lastSync != null)
              Text(
                'Last sync: ${_formatDate(calendar.lastSync!)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (syncStatus.isSyncing)
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _showDeleteDialog(context, ref, calendar),
            ),
          ],
        ),
        onTap: () => _showCalendarDetails(context, calendar),
      ),
    );
  }

  Widget _buildAddCalendarButton(BuildContext context, WidgetRef ref) {
    return Container(
      margin: const EdgeInsets.all(16),
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: () => _showAddCalendarDialog(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Add Calendar'),
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 16),
        ),
      ),
    );
  }

  Widget _buildSyncStatusCard(SyncStatus status) {
    Color statusColor;
    IconData statusIcon;
    String statusText;

    if (status.isSyncing) {
      statusColor = Colors.blue;
      statusIcon = Icons.sync;
      statusText = 'Syncing...';
    } else if (status.isSuccess) {
      statusColor = Colors.green;
      statusIcon = Icons.check_circle;
      statusText = 'Sync completed';
    } else if (status.error != null) {
      statusColor = Colors.red;
      statusIcon = Icons.error;
      statusText = 'Sync failed';
    } else {
      statusColor = Colors.grey;
      statusIcon = Icons.sync_disabled;
      statusText = 'Not synced';
    }

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: ListTile(
        leading: Icon(statusIcon, color: statusColor),
        title: Text(statusText),
        subtitle: status.eventsProcessed != null
            ? Text('${status.eventsProcessed} events processed')
            : null,
      ),
    );
  }

  Widget _buildSyncAllButton(
    BuildContext context,
    WidgetRef ref,
    SyncStatus syncStatus,
  ) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: syncStatus.isSyncing
            ? null
            : () => _performSync(context, ref),
        icon: const Icon(Icons.cloud_sync),
        label: const Text('Sync All Calendars'),
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 16),
        ),
      ),
    );
  }

  Widget _buildAboutCard(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: ListTile(
        leading: const Icon(Icons.info_outline),
        title: const Text('LifeOps Mobile'),
        subtitle: const Text('Version 1.0.0\nPriority-based time management'),
        onTap: () {
          showAboutDialog(
            context: context,
            applicationName: 'LifeOps',
            applicationVersion: '1.0.0',
            applicationLegalese: 'MIT License',
          );
        },
      ),
    );
  }

  void _showAddCalendarDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (context) => const AddCalendarDialog(),
    );
  }

  void _showDeleteDialog(
    BuildContext context,
    WidgetRef ref,
    Calendar calendar,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove Calendar'),
        content: Text('Are you sure you want to remove ${calendar.displayName ?? calendar.name}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              ref.read(calendarNotifierProvider.notifier).removeCalendar(calendar.id!);
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('${calendar.name} removed')),
              );
            },
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
  }

  void _showCalendarDetails(BuildContext context, Calendar calendar) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(calendar.displayName ?? calendar.name),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildDetailRow('Provider', calendar.provider),
            _buildDetailRow('URL', calendar.caldavUrl),
            if (calendar.username != null)
              _buildDetailRow('Username', calendar.username!),
            if (calendar.lastSync != null)
              _buildDetailRow('Last Sync', _formatDate(calendar.lastSync!)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: Text(value, softWrap: true),
          ),
        ],
      ),
    );
  }

  void _performSync(BuildContext context, WidgetRef ref) {
    ref.read(syncStateProvider.notifier).setSyncing();

    // TODO: Implement actual sync logic
    Future.delayed(const Duration(seconds: 2), () {
      ref.read(syncStateProvider.notifier).setSuccess(eventsProcessed: 5);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sync completed successfully')),
      );
    });
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inMinutes < 1) {
      return 'Just now';
    } else if (diff.inMinutes < 60) {
      return '${diff.inMinutes}m ago';
    } else if (diff.inHours < 24) {
      return '${diff.inHours}h ago';
    } else {
      return '${diff.inDays}d ago';
    }
  }
}
