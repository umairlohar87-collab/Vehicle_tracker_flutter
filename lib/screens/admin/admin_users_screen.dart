import 'package:material_ui/material_ui.dart';

import '../../core/constants.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../models/admin_user.dart';
import '../../repositories/admin_repo.dart';
import '../../services/api_client.dart';
import '../../widgets/common_widgets.dart';

/// Admin only (drawer entry shown when user.role == ADMIN; the backend also
/// enforces it): approve or reject new accounts.
class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  static const _tabs = ['PENDING', 'APPROVED', 'REJECTED', 'ALL'];

  final _repo = AdminRepo();
  String _status = 'PENDING';
  List<AdminUser>? _users;
  final Set<String> _busy = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final status = _status;
    try {
      final users = await _repo.users(status);
      if (mounted && status == _status) setState(() => _users = users);
    } catch (e) {
      if (!mounted) return;
      setState(() => _users = const []);
      showSnack(context, apiErrorMessage(e), error: true);
    }
  }

  Future<void> _decide(AdminUser u, bool approve) async {
    setState(() => _busy.add(u.id));
    try {
      if (approve) {
        await _repo.approve(u.id);
      } else {
        await _repo.reject(u.id);
      }
      if (!mounted) return;
      showSnack(context, '${u.name.isEmpty ? u.phone : u.name} ${approve ? 'approved' : 'rejected'}');
      await _load();
    } catch (e) {
      if (mounted) showSnack(context, apiErrorMessage(e), error: true);
    } finally {
      if (mounted) setState(() => _busy.remove(u.id));
    }
  }

  Color _statusColor(String s) => switch (s) {
        'APPROVED' => AppColors.success,
        'REJECTED' => AppColors.danger,
        _ => AppColors.warning,
      };

  @override
  Widget build(BuildContext context) {
    final users = _users;
    return DefaultTabController(
      length: _tabs.length,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('User Approvals'),
          bottom: TabBar(
            isScrollable: true,
            onTap: (i) {
              setState(() {
                _status = _tabs[i];
                _users = null;
              });
              _load();
            },
            tabs: [for (final t in _tabs) Tab(text: capitalize(t.toLowerCase()))],
          ),
        ),
        body: RefreshIndicator(
          onRefresh: _load,
          child: users == null
              ? const Center(child: CircularProgressIndicator())
              : users.isEmpty
                  ? ListView(children: const [
                      EmptyState(icon: Icons.how_to_reg_outlined, title: 'No users here'),
                    ])
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: users.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, i) {
                        final u = users[i];
                        final busy = _busy.contains(u.id);
                        return PageBody(
                          child: AppCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    IconBubble(Icons.person_outline, color: _statusColor(u.approvalStatus)),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(u.name.isEmpty ? '(no name)' : u.name,
                                              style: const TextStyle(fontWeight: FontWeight.w700)),
                                          Text(u.phone, style: const TextStyle(fontSize: 13)),
                                          Text('Signed up ${relativeTime(u.createdAt)} · ${u.role}',
                                              style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                                        ],
                                      ),
                                    ),
                                    Badge2(capitalize(u.approvalStatus.toLowerCase()), color: _statusColor(u.approvalStatus)),
                                  ],
                                ),
                                if (u.approvalStatus != 'APPROVED' || u.role != 'ADMIN') ...[
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      if (u.approvalStatus != 'REJECTED')
                                        Expanded(
                                          child: OutlinedButton(
                                            onPressed: busy ? null : () => _decide(u, false),
                                            style: OutlinedButton.styleFrom(
                                              foregroundColor: AppColors.danger,
                                              side: const BorderSide(color: AppColors.danger),
                                              minimumSize: const Size.fromHeight(42),
                                            ),
                                            child: const Text('Reject'),
                                          ),
                                        ),
                                      if (u.approvalStatus == 'PENDING') const SizedBox(width: 10),
                                      if (u.approvalStatus != 'APPROVED')
                                        Expanded(
                                          child: FilledButton(
                                            onPressed: busy ? null : () => _decide(u, true),
                                            style: FilledButton.styleFrom(
                                              backgroundColor: AppColors.success,
                                              minimumSize: const Size.fromHeight(42),
                                            ),
                                            child: const Text('Approve'),
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                        );
                      },
                    ),
        ),
      ),
    );
  }
}
