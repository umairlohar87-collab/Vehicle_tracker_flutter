import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../providers/notification_provider.dart';
import '../widgets/common_widgets.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final np = context.watch<NotificationProvider>();
    final items = np.items;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          TextButton(
            onPressed: np.unreadCount == 0
                ? null
                : () async {
                    await np.markAllRead();
                    if (context.mounted) showSnack(context, 'All notifications marked as read');
                  },
            child: const Text('Mark all as read'),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => np.reload().catchError((_) {}),
        child: items.isEmpty
            ? ListView(children: const [
                EmptyState(icon: Icons.notifications_none, title: 'No notifications', message: 'You’re all caught up.'),
              ])
            : ListView.separated(
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: items.length,
                separatorBuilder: (_, _) => const Divider(height: 1, indent: 72),
                itemBuilder: (context, i) {
                  final n = items[i];
                  return PageBody(
                    child: Material(
                      color: n.isRead ? Colors.transparent : AppColors.primary.withValues(alpha: 0.04),
                      child: ListTile(
                        onTap: () => np.markRead(n),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                        leading: IconBubble(
                          n.isRead ? Icons.notifications_none : Icons.notifications_active_outlined,
                          color: n.isRead ? AppColors.textSecondary : AppColors.primary,
                        ),
                        title: Text(
                          n.title,
                          style: TextStyle(
                            fontWeight: n.isRead ? FontWeight.w400 : FontWeight.w800,
                            color: AppColors.text,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 2),
                            Text(n.body,
                                style: TextStyle(
                                  color: n.isRead ? AppColors.textSecondary : AppColors.text,
                                  fontWeight: n.isRead ? FontWeight.w400 : FontWeight.w600,
                                )),
                            const SizedBox(height: 4),
                            Text(relativeTime(n.createdAt), style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                          ],
                        ),
                        trailing: n.isRead
                            ? null
                            : Container(
                                width: 10,
                                height: 10,
                                decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                              ),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
