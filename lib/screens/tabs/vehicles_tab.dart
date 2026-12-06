import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/routes.dart';
import '../../models/fleet_models.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_client.dart';
import '../../widgets/common_widgets.dart';

class VehiclesTab extends StatefulWidget {
  const VehiclesTab({super.key});

  @override
  State<VehiclesTab> createState() => _VehiclesTabState();
}

class _VehiclesTabState extends State<VehiclesTab> {
  List<VehicleListItem> _vehicles = const [];
  String _query = '';
  String? _statusFilter;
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
      if (_vehicles.isEmpty) _loading = true;
      _error = null;
    });
    try {
      final json = await api.get('/api/v1/vehicles');
      final list = ((json['vehicles'] as List<dynamic>?) ?? const [])
          .map((e) => VehicleListItem.fromJson(e as Map<String, dynamic>))
          .toList();
      if (!mounted) return;
      setState(() {
        _vehicles = list;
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

  Future<void> _showAddDialog() async {
    final plateCtrl = TextEditingController();
    final makeCtrl = TextEditingController();
    final modelCtrl = TextEditingController();
    final api = context.read<ApiClient>();

    final createdId = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add vehicle'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: plateCtrl,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(labelText: 'Plate *'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: makeCtrl,
              decoration: const InputDecoration(labelText: 'Make'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: modelCtrl,
              decoration: const InputDecoration(labelText: 'Model'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final plate = plateCtrl.text.trim();
              if (plate.isEmpty) return;
              try {
                final res = await api.post(
                  '/api/v1/vehicles',
                  body: {
                    'plate': plate,
                    'status': 'ACTIVE',
                    if (makeCtrl.text.trim().isNotEmpty) 'make': makeCtrl.text.trim(),
                    if (modelCtrl.text.trim().isNotEmpty) 'model': modelCtrl.text.trim(),
                  },
                );
                if (ctx.mounted) Navigator.of(ctx).pop(res['id'] as String?);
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

    plateCtrl.dispose();
    makeCtrl.dispose();
    modelCtrl.dispose();

    if (createdId != null && mounted) {
      await _load();
      if (mounted) {
        context.pushNamed(
          AppRoutes.vehicleDetail,
          pathParameters: {'id': createdId},
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final canWrite = context.watch<AuthProvider>().can('vehicle:write');

    final q = _query.trim().toLowerCase();
    final filtered = _vehicles.where((v) {
      if (_statusFilter != null && v.status != _statusFilter) return false;
      if (q.isEmpty) return true;
      return [v.plate, v.make, v.model, v.driver?.name, v.device?.imei]
          .any((f) => f != null && f.toLowerCase().contains(q));
    }).toList();

    if (_loading && _vehicles.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _vehicles.isEmpty) {
      return ErrorRetryView(message: _error!, onRetry: _load);
    }

    return Scaffold(
      floatingActionButton: canWrite
          ? FloatingActionButton(
              onPressed: _showAddDialog,
              child: const Icon(Icons.add),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Search plate, make, driver or IMEI',
              ),
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final s in ['ACTIVE', 'MAINTENANCE', 'INACTIVE']) ...[
                    FilterChip(
                      label: Text(Formatters.humanize(s)),
                      selected: _statusFilter == s,
                      onSelected: (selected) =>
                          setState(() => _statusFilter = selected ? s : null),
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: filtered.isEmpty
                  ? EmptyStateView(
                      icon: Icons.directions_car_outlined,
                      title: _vehicles.isEmpty
                          ? 'No vehicles yet'
                          : 'No vehicles match',
                      subtitle: _vehicles.isEmpty
                          ? 'Add a vehicle to start tracking.'
                          : 'Try another search or status filter.',
                    )
                  : Column(
                      children: [
                        for (int i = 0; i < filtered.length; i++) ...[
                          if (i > 0) const Divider(height: 1),
                          ListTile(
                            leading: CircleAvatar(
                              child: Text(
                                filtered[i].plate.isNotEmpty
                                    ? filtered[i].plate[0]
                                    : 'V',
                              ),
                            ),
                            title: Text(
                              filtered[i].plate,
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            subtitle: Text(
                              [
                                filtered[i].displayLabel,
                                if (filtered[i].driver?.name != null)
                                  filtered[i].driver!.name!,
                                if (filtered[i].device != null)
                                  'Tracker ${Formatters.humanize(filtered[i].device!.status).toLowerCase()}',
                              ].join(' · '),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                StatusBadge(
                                  label: Formatters.humanize(filtered[i].status),
                                  color: vehicleStatusColor(filtered[i].status),
                                ),
                                const SizedBox(width: 4),
                                const Icon(Icons.chevron_right),
                              ],
                            ),
                            onTap: () async {
                              await context.pushNamed(
                                AppRoutes.vehicleDetail,
                                pathParameters: {'id': filtered[i].id},
                              );
                              if (mounted) _load();
                            },
                          ),
                        ],
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
