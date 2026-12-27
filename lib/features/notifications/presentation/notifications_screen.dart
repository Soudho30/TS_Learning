import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers/firebase_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_widgets.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifications = ref.watch(notificationsProvider);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          IconButton(
            tooltip: 'Mark all as read',
            onPressed: () async {
              await ref.read(notificationRepositoryProvider).markAllAsRead();
              ref.invalidate(notificationsProvider);
            },
            icon: const Icon(Icons.done_all_rounded),
          ),
        ],
      ),
      body: ResponsiveContent(
        child: notifications.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => const EmptyStateView(
            icon: Icons.wifi_off_rounded,
            title: 'Notifications unavailable',
            message: 'Notifications could not be loaded.',
          ),
          data: (items) {
            if (items.isEmpty) {
              return const EmptyStateView(
                icon: Icons.notifications_none_rounded,
                title: 'All caught up',
                message: 'No notifications yet.',
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final notification = items[index];
                final unread = !notification.read;

                return ModernPanelCard(
                  color: unread ? const Color(0xFFF2F6FF) : AppColors.surface,
                  borderColor: unread
                      ? const Color(0xFFCADBFF)
                      : AppColors.border,
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      unread
                          ? const GradientIconBadge(
                              icon: Icons.notifications_active_rounded,
                              size: 40,
                              iconSize: 20,
                              radius: 12,
                            )
                          : const SoftIconBadge(
                              icon: Icons.notifications_none_rounded,
                              size: 40,
                              iconSize: 20,
                              radius: 12,
                              backgroundColor: Color(0xFFECEFF6),
                              iconColor: AppColors.mutedInk,
                            ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    notification.title,
                                    style: TextStyle(
                                      color: AppColors.headingInk,
                                      fontSize: 15,
                                      fontWeight: unread
                                          ? FontWeight.w800
                                          : FontWeight.w600,
                                    ),
                                  ),
                                ),
                                if (unread)
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: const BoxDecoration(
                                      color: AppColors.primaryBlue,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              notification.body,
                              style: const TextStyle(
                                color: AppColors.mutedInk,
                                fontSize: 13.5,
                                height: 1.35,
                              ),
                            ),
                            if (unread) ...[
                              const SizedBox(height: 8),
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton.icon(
                                  onPressed: () => ref
                                      .read(notificationRepositoryProvider)
                                      .markAsRead(notification.id),
                                  style: TextButton.styleFrom(
                                    visualDensity: VisualDensity.compact,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.check_rounded,
                                    size: 16,
                                  ),
                                  label: const Text('Mark read'),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
