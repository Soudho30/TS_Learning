import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers/firebase_providers.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifications = ref.watch(notificationsProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          IconButton(
            tooltip: 'Mark all as read',
            onPressed: () async {
              await ref
                  .read(notificationRepositoryProvider)
                  .markAllAsRead();
              ref.invalidate(notificationsProvider);
            },
            icon: const Icon(Icons.done_all),
          ),
        ],
      ),
      body: notifications.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => const Center(
          child: Text('Notifications could not be loaded.'),
        ),
        data: (items) {
          if (items.isEmpty) {
            return const Center(child: Text('No notifications yet.'));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (_, _) => const Divider(),
            itemBuilder: (context, index) {
              final notification = items[index];
              return ListTile(
                leading: Icon(
                  notification.read
                      ? Icons.notifications_none
                      : Icons.notifications_active,
                ),
                title: Text(notification.title),
                subtitle: Text(notification.body),
                trailing: notification.read
                    ? null
                    : TextButton(
                        onPressed: () => ref
                            .read(notificationRepositoryProvider)
                            .markAsRead(notification.id),
                        child: const Text('Mark read'),
                      ),
              );
            },
          );
        },
      ),
    );
  }
}
