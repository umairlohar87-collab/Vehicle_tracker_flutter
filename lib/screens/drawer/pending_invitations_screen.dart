import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../models/fleet_models.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_client.dart';
import '../../widgets/common_widgets.dart';

/// Displays organization members (`GET /api/v1/members`) alongside a placeholder
/// for pending invitations (which has no dedicated backend endpoint).
class PendingInvitationsScreen extends StatefulWidget {
  const PendingInvitationsScreen({super.key});

  @override
  State<PendingInvitationsScreen> createState() =>
      _PendingInvitationsScreenState();
}

class _PendingInvitationsScreenState extends State<PendingInvitationsScreen> {
  List<MemberItem> _members = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final auth = context.read<AuthProvider>();
    if (!auth.can('user:manage')) {
      setState(() {
        _loading = false;
        _error = null;
      });
      return;
    }

    final api = context.read<ApiClient>();
    setState(() {
      if (_members.isEmpty) _loading = true;
      _error = null;
    });
    try {
      final json = await api.get('/api/v1/members');
      final list = ((json['members'] as List<dynamic>?) ?? const [])
          .map((e) => MemberItem.fromJson(e as Map<String, dynamic>))
          .toList();
      if (!mounted) return;
      setState(() {
        _members = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Pending Invitations')),
      body: _loading && _members.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : _error != null && _members.isEmpty
              ? ErrorRetryView(message: _error!, onRetry: _load)
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    // TODO: endpoint missing — no /api/v1/invitations endpoint exists in the backend.
                    const Card(
                      child: ListTile(
                        leading: Icon(Icons.mail_outline),
                        title: Text('Pending invitations'),
                        subtitle: Text(
                          'TODO: endpoint missing — no invitations API route exists in the backend yet.',
                        ),
                        trailing: StatusBadge(
                          label: 'Missing API',
                          color: AppColors.warning,
                        ),
                      ),
                    ),
                    if (_members.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Text(
                        'Organization members',
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      Card(
                        child: Column(
                          children: [
                            for (int i = 0; i < _members.length; i++) ...[
                              if (i > 0) const Divider(height: 1),
                              ListTile(
                                title: Text(
                                  _members[i].name ?? _members[i].email,
                                ),
                                subtitle: Text(_members[i].email),
                                trailing: StatusBadge(
                                  label: Formatters.humanize(_members[i].role),
                                  color: AppColors.info,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
    );
  }
}
