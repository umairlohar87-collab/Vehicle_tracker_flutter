import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../models/fleet_models.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_client.dart';
import '../../widgets/common_widgets.dart';

/// Upcoming & overdue maintenance reminders backed by `/api/v1/maintenance`.
class ReminderTab extends StatefulWidget {
  const ReminderTab({super.key});

  @override
  State<ReminderTab> createState() => _ReminderTabState();
}

class _ReminderTabState extends State<ReminderTab> {
  List<MaintenanceRecord> _records = const [];
  String _filter = 'open'; // open | overdue | done | all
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
      if (_records.isEmpty) _loading = true;
      _error = null;
    });
    try {
      final json = await api.get('/api/v1/maintenance');
      final list = ((json['records'] as List<dynamic>?) ?? const [])
          .map((e) => MaintenanceRecord.fromJson(e as Map<String, dynamic>))
          .toList();
      if (!mounted) return;
      setState(() {
        _records = list;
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

  Future<void> _markComplete(MaintenanceRecord r) async {
    final api = context.read<ApiClient>();
    try {
      await api.post('/api/v1/maintenance/${r.id}/complete');
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final canWrite = context.watch<AuthProvider>().can('vehicle:write');

    if (_loading && _records.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _records.isEmpty) {
      return ErrorRetryView(message: _error!, onRetry: _load);
    }

    final shown = _records.where((r) {
      switch (_filter) {
        case 'overdue':
          return r.isOverdue;
        case 'done':
          return r.status == 'COMPLETED' || r.status == 'CANCELLED';
        case 'all':
          return true;
        default:
          return r.status == 'SCHEDULED' || r.status == 'IN_PROGRESS';
      }
    }).toList();

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'open', label: Text('Upcoming')),
              ButtonSegment(value: 'overdue', label: Text('Overdue')),
              ButtonSegment(value: 'done', label: Text('Done')),
              ButtonSegment(value: 'all', label: Text('All')),
            ],
            selected: {_filter},
            onSelectionChanged: (v) => setState(() => _filter = v.first),
          ),
          const SizedBox(height: 12),
          Card(
            child: shown.isEmpty
                ? const EmptyStateView(
                    icon: Icons.event_available_outlined,
                    title: 'No reminders here',
                    subtitle: 'Scheduled maintenance reminders will appear here.',
                  )
                : Column(
                    children: [
                      for (int i = 0; i < shown.length; i++) ...[
                        if (i > 0) const Divider(height: 1),
                        ListTile(
                          leading: Icon(
                            shown[i].isOverdue
                                ? Icons.warning_amber_rounded
                                : Icons.build_outlined,
                            color: shown[i].isOverdue
                                ? AppColors.danger
                                : null,
                          ),
                          title: Text(shown[i].title),
                          subtitle: Text(
                            [
                              if (shown[i].vehicle != null) shown[i].vehicle!.plate,
                              Formatters.humanize(shown[i].kind),
                              if (shown[i].dueAt != null)
                                'Due ${Formatters.date(shown[i].dueAt)}',
                              if (shown[i].dueOdometer != null)
                                'at ${Formatters.odometer(shown[i].dueOdometer)}',
                              if (shown[i].costCents != null)
                                Formatters.moneyCents(shown[i].costCents),
                            ].join(' · '),
                          ),
                          trailing: canWrite &&
                                  (shown[i].status == 'SCHEDULED' ||
                                      shown[i].status == 'IN_PROGRESS')
                              ? IconButton(
                                  tooltip: 'Mark done',
                                  icon: const Icon(Icons.check_circle_outline),
                                  onPressed: () => _markComplete(shown[i]),
                                )
                              : StatusBadge(
                                  label: Formatters.humanize(shown[i].status),
                                  color: shown[i].status == 'COMPLETED'
                                      ? AppColors.success
                                      : AppColors.info,
                                ),
                        ),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
