import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/routes.dart';
import '../../models/fleet_models.dart';
import '../../services/api_client.dart';
import '../../widgets/common_widgets.dart';

/// Shows fleet vehicles from `GET /api/v1/vehicles`.
///
/// // TODO: endpoint missing — cross-user vehicle sharing endpoint does not exist
/// in the backend; vehicles are scoped to the user's organization.
class SharedVehiclesScreen extends StatefulWidget {
  const SharedVehiclesScreen({super.key});

  @override
  State<SharedVehiclesScreen> createState() => _SharedVehiclesScreenState();
}

class _SharedVehiclesScreenState extends State<SharedVehiclesScreen> {
  List<VehicleListItem> _vehicles = const [];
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
    return Scaffold(
      appBar: AppBar(title: const Text('Shared Vehicles')),
      body: _loading && _vehicles.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : _error != null && _vehicles.isEmpty
              ? ErrorRetryView(message: _error!, onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      const Card(
                        child: ListTile(
                          leading: Icon(Icons.info_outline),
                          title: Text('Organization fleet'),
                          subtitle: Text(
                            // TODO: endpoint missing — dedicated shared-vehicles endpoint not present in backend.
                            'Showing vehicles shared across your organization (/api/v1/vehicles).',
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Card(
                        child: _vehicles.isEmpty
                            ? const EmptyStateView(
                                icon: Icons.share_outlined,
                                title: 'No shared vehicles',
                              )
                            : Column(
                                children: [
                                  for (int i = 0; i < _vehicles.length; i++) ...[
                                    if (i > 0) const Divider(height: 1),
                                    ListTile(
                                      title: Text(_vehicles[i].plate),
                                      subtitle: Text(
                                        '${_vehicles[i].displayLabel} · ${_vehicles[i].driver?.name ?? 'Unassigned'}',
                                      ),
                                      trailing: StatusBadge(
                                        label: Formatters.humanize(
                                          _vehicles[i].status,
                                        ),
                                        color: vehicleStatusColor(
                                          _vehicles[i].status,
                                        ),
                                      ),
                                      onTap: () => context.pushNamed(
                                        AppRoutes.vehicleDetail,
                                        pathParameters: {'id': _vehicles[i].id},
                                      ),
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
