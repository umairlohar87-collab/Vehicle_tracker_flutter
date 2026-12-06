import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../models/fleet_models.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_client.dart';
import '../../services/push_service.dart';
import '../../widgets/common_widgets.dart';

class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  OrganizationInfo? _org;
  List<DeviceItem> _devices = const [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _loadExtras();
  }

  Future<void> _loadExtras() async {
    final api = context.read<ApiClient>();
    final auth = context.read<AuthProvider>();
    setState(() => _loading = true);
    try {
      await auth.refreshMe();
    } catch (_) {}
    try {
      final orgJson = await api.get('/api/v1/organization');
      if (orgJson['organization'] is Map<String, dynamic>) {
        _org = OrganizationInfo.fromJson(
          orgJson['organization'] as Map<String, dynamic>,
        );
      }
    } catch (_) {}
    if (auth.can('device:read')) {
      try {
        final devJson = await api.get('/api/v1/devices');
        _devices = ((devJson['devices'] as List<dynamic>?) ?? const [])
            .map((e) => DeviceItem.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {}
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _editName() async {
    final auth = context.read<AuthProvider>();
    final api = context.read<ApiClient>();
    final ctrl = TextEditingController(text: auth.user?.name ?? '');
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit profile'),
        content: TextField(
          controller: ctrl,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'Name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              try {
                await api.patch('/api/v1/me', body: {'name': ctrl.text.trim()});
                await auth.refreshMe();
                if (ctx.mounted) Navigator.of(ctx).pop(true);
              } catch (e) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    SnackBar(content: Text(e.toString())),
                  );
                }
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (saved == true && mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final theme = Theme.of(context);

    return RefreshIndicator(
      onRefresh: _loadExtras,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: CircleAvatar(
                radius: 22,
                child: Text(
                  (user?.displayName.isNotEmpty ?? false)
                      ? user!.displayName[0].toUpperCase()
                      : 'U',
                ),
              ),
              title: Text(user?.displayName ?? 'Authenticated User'),
              subtitle: Text(
                user != null
                    ? '${user.email} · ${Formatters.humanize(user.role)}'
                    : 'Offline session',
              ),
              trailing: user != null
                  ? IconButton(
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: _editName,
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 14),
          if (_org != null) ...[
            Text(
              'Organization',
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Card(
              child: ListTile(
                title: Text(_org!.name),
                subtitle: Text(
                  '${_org!.timezone} · ${_org!.usersCount} members · ${_org!.vehiclesCount} vehicles · ${_org!.devicesCount} trackers',
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],
          if (_devices.isNotEmpty) ...[
            Text(
              'Trackers',
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Card(
              child: Column(
                children: [
                  for (int i = 0; i < _devices.length; i++) ...[
                    if (i > 0) const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.router_outlined),
                      title: Text(_devices[i].imei),
                      subtitle: Text(
                        [
                          _devices[i].vehicle?.plate ?? 'Unassigned',
                          Formatters.humanize(_devices[i].status),
                          if (_devices[i].lastSeenAt != null)
                            'seen ${Formatters.relative(_devices[i].lastSeenAt)}',
                        ].join(' · '),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],
          Text(
            'Push notifications',
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Builder(
            builder: (ctx) {
              final push = ctx.watch<PushService?>();
              if (push == null) {
                return const Card(
                  child: ListTile(
                    leading: Icon(Icons.notifications_off_outlined),
                    title: Text('Push service unavailable'),
                  ),
                );
              }
              final badgeColor = switch (push.status) {
                PushRegistrationStatus.registered => AppColors.success,
                PushRegistrationStatus.denied ||
                PushRegistrationStatus.error =>
                  AppColors.danger,
                _ => AppColors.warning,
              };
              final badgeLabel = switch (push.status) {
                PushRegistrationStatus.registered => 'Active',
                PushRegistrationStatus.denied => 'Denied',
                PushRegistrationStatus.unconfigured => 'Not configured',
                PushRegistrationStatus.error => 'Error',
                PushRegistrationStatus.idle => 'Pending',
              };
              return Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.notifications_active_outlined),
                      title: const Text('Theft alert pushes'),
                      subtitle: Text(push.statusReason),
                      trailing: StatusBadge(label: badgeLabel, color: badgeColor),
                    ),
                    if (push.status != PushRegistrationStatus.registered)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: OutlinedButton(
                            onPressed: () => push.registerToken(),
                            child: const Text('Register device'),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 14),
          Text(
            'Connection',
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Card(
            child: ListTile(
              leading: const Icon(Icons.dns_outlined),
              title: const Text('Backend Server'),
              subtitle: Text(auth.serverUrl),
            ),
          ),
          if (_loading) ...[
            const SizedBox(height: 12),
            const Center(child: LinearProgressIndicator()),
          ],
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: () => auth.signOut(),
            icon: const Icon(Icons.logout),
            label: const Text('Logout'),
          ),
        ],
      ),
    );
  }
}
