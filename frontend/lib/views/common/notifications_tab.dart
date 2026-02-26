import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/api_client.dart';

class NotificationsTab extends StatefulWidget {
  const NotificationsTab({super.key});

  @override
  State<NotificationsTab> createState() => _NotificationsTabState();
}

class _NotificationsTabState extends State<NotificationsTab> {
  bool _loading = false;
  String? _error;
  List<Map<String, dynamic>> _notifications = [];

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final api = context.read<ApiClient>();
      final result = await api.get('/notifications/me');
      if (result is List) {
        _notifications = result.cast<Map<String, dynamic>>();
      } else {
        _error = 'Unexpected response format from server';
      }
    } catch (e) {
      _error = e.toString();
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _error!,
                style: const TextStyle(color: Colors.red),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: _loadNotifications,
                child: const Text('Retry'),
              )
            ],
          ),
        ),
      );
    }

    if (_notifications.isEmpty) {
      return const Center(child: Text('No notifications.'));
    }

    return RefreshIndicator(
      onRefresh: _loadNotifications,
      child: ListView.builder(
        padding: const EdgeInsets.all(8),
        itemCount: _notifications.length,
        itemBuilder: (context, index) {
          final n = _notifications[index];
          final isRead = n['is_read'] == true;
          final createdAt = n['created_at']?.toString() ?? '';

          return Card(
            margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
            child: ListTile(
              title: Text(n['title'] as String? ?? 'Notification'),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (n['body'] != null)
                    Text(n['body'] as String),
                  Text(
                    createdAt,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
              trailing: isRead
                  ? const Icon(Icons.mark_email_read, color: Colors.grey)
                  : const Icon(Icons.mark_email_unread, color: Colors.red),
              onTap: isRead ? null : () => _markAsRead(n),
            ),
          );
        },
      ),
    );
  }

  Future<void> _markAsRead(Map<String, dynamic> notification) async {
    final id = notification['id'] as String?;
    if (id == null) return;
    try {
      final api = context.read<ApiClient>();
      final updated = await api.patch('/notifications/$id/read', {});
      if (!mounted) return;
      setState(() {
        final index = _notifications.indexWhere((n) => n['id'] == id);
        if (index != -1) {
          _notifications[index] = updated;
        }
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to mark as read: $e')),
      );
    }
  }
}

