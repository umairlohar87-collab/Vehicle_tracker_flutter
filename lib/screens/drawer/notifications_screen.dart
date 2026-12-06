import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../models/fleet_models.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_client.dart';
import '../../widgets/common_widgets.dart';

/// Alerts / Notification log + Alert rules backed by `/api/v1/alerts` and `/api/v1/alert-rules`.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool _onlyOpen = true;
  String? _severity;
  List<AlertItem> _alerts = const [];
  List<AlertRuleItem> _rules = const [];
  int _unacknowledged = 0;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final api = context.read<ApiClient>();
    setState(() {
      if (_alerts.isEmpty) _loading = true;
      _error = null;
    });
    final params = <String>[
      if (_onlyOpen) 'open=1',
      if (_severity != null) 'severity=$_severity',
    ];
    final query = params.isEmpty ? '' : '?${params.join('&')}';

    try {
      final json = await api.get('/api/v1/alerts$query');
      final list = ((json['alerts'] as List<dynamic>?) ?? const [])
          .map((e) => AlertItem.fromJson(e as Map<String, dynamic>))
          .toList();
      final unack = (json['unacknowledged'] as num?)?.toInt() ?? 0;

      List<AlertRuleItem> rules = const [];
      try {
        final rulesJson = await api.get('/api/v1/alert-rules');
        rules = ((rulesJson['rules'] as List<dynamic>?) ?? const [])
            .map((e) => AlertRuleItem.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {}

      if (!mounted) return;
      setState(() {
        _alerts = list;
        _unacknowledged = unack;
        _rules = rules;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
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

  Future<void> _ack(String id) async {
    try {
      await context.read<ApiClient>().post('/api/v1/alerts/$id/acknowledge');
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    }
  }

  Future<void> _ackAll() async {
    try {
      await context.read<ApiClient>().post('/api/v1/alerts/acknowledge-all');
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    }
  }

  Future<void> _toggleRule(AlertRuleItem rule) async {
    try {
      await context.read<ApiClient>().post('/api/v1/alert-rules/${rule.id}/toggle');
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final canAck = auth.can('alert:acknowledge');
    final canConfigure = auth.can('alert:configure');
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notification'),
        actions: [
          if (canAck && _unacknowledged > 0)
            TextButton(
              onPressed: _ackAll,
              child: const Text('Ack all'),
            ),
        ],
      ),
      body: _loading && _alerts.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : _error != null && _alerts.isEmpty
              ? ErrorRetryView(message: _error!, onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      SegmentedButton<bool>(
                        segments: [
                          ButtonSegment(
                            value: true,
                            label: Text('Open ($_unacknowledged)'),
                          ),
                          const ButtonSegment(value: false, label: Text('All')),
                        ],
                        selected: {_onlyOpen},
                        onSelectionChanged: (v) {
                          setState(() => _onlyOpen = v.first);
                          _load();
                        },
                      ),
                      const SizedBox(height: 10),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (final sev in ['CRITICAL', 'WARNING', 'INFO']) ...[
                              FilterChip(
                                label: Text(Formatters.humanize(sev)),
                                selected: _severity == sev,
                                onSelected: (selected) {
                                  setState(
                                    () => _severity = selected ? sev : null,
                                  );
                                  _load();
                                },
                              ),
                              const SizedBox(width: 8),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Card(
                        child: _alerts.isEmpty
                            ? const EmptyStateView(
                                icon: Icons.notifications_none,
                                title: 'No alerts',
                                subtitle: 'All caught up.',
                              )
                            : Column(
                                children: [
                                  for (int i = 0; i < _alerts.length; i++) ...[
                                    if (i > 0) const Divider(height: 1),
                                    AlertListTile(
                                      alert: _alerts[i],
                                      trailing: canAck && !_alerts[i].isAcknowledged
                                          ? IconButton(
                                              tooltip: 'Acknowledge',
                                              icon: const Icon(
                                                Icons.check_circle_outline,
                                              ),
                                              onPressed: () => _ack(_alerts[i].id),
                                            )
                                          : null,
                                    ),
                                  ],
                                ],
                              ),
                      ),
                      if (_rules.isNotEmpty) ...[
                        const SizedBox(height: 18),
                        Text(
                          'Alert rules',
                          style: theme.textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 8),
                        Card(
                          child: Column(
                            children: [
                              for (int i = 0; i < _rules.length; i++) ...[
                                if (i > 0) const Divider(height: 1),
                                SwitchListTile(
                                  title: Text(_rules[i].name),
                                  subtitle: Text(
                                    '${Formatters.humanize(_rules[i].kind)} · ${Formatters.humanize(_rules[i].severity)}',
                                  ),
                                  value: _rules[i].active,
                                  onChanged: canConfigure
                                      ? (_) => _toggleRule(_rules[i])
                                      : null,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
    );
  }
}
