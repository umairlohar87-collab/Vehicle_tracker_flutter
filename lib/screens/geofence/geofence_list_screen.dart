import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/nav.dart';
import '../../core/theme.dart';
import '../../models/geofence.dart';
import '../../providers/vehicle_provider.dart';
import '../../repositories/geofence_repo.dart';
import '../../services/api_client.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/vehicle_selector.dart';
import '../map_screen.dart';
import 'geofence_form_screen.dart';

/// Geofences of one vehicle: list, active switch, edit, delete.
class GeofenceListScreen extends StatefulWidget {
  final String? vehicleId;
  const GeofenceListScreen({super.key, this.vehicleId});

  @override
  State<GeofenceListScreen> createState() => _GeofenceListScreenState();
}

class _GeofenceListScreenState extends State<GeofenceListScreen> {
  final _repo = GeofenceRepo();
  String? _vehicleId;
  List<Geofence>? _items;

  @override
  void initState() {
    super.initState();
    final vehicles = context.read<VehicleProvider>().vehicles;
    _vehicleId = widget.vehicleId ?? (vehicles.isNotEmpty ? vehicles.first.id : null);
    _load();
  }

  Future<void> _load() async {
    final id = _vehicleId;
    if (id == null) {
      setState(() => _items = const []);
      return;
    }
    try {
      final items = await _repo.forVehicle(id);
      if (mounted && id == _vehicleId) setState(() => _items = items);
    } catch (e) {
      if (!mounted) return;
      setState(() => _items = const []);
      showSnack(context, apiErrorMessage(e), error: true);
    }
  }

  Future<void> _toggle(Geofence g, bool active) async {
    try {
      await _repo.setActive(g.id!, active);
      await _load();
    } catch (e) {
      if (mounted) showSnack(context, apiErrorMessage(e), error: true);
    }
  }

  Future<void> _delete(Geofence g) async {
    final ok = await confirmDialog(context, title: 'Delete ${g.name}?', message: 'Alerts for this area will stop.');
    if (!ok) return;
    try {
      await _repo.delete(g.id!);
      await _load();
      if (mounted) showSnack(context, 'Geofence deleted');
    } catch (e) {
      if (mounted) showSnack(context, apiErrorMessage(e), error: true);
    }
  }

  Future<void> _openForm([Geofence? g]) async {
    final id = _vehicleId;
    if (id == null) return;
    final saved = await push<bool>(context, GeofenceFormScreen(vehicleId: id, geofence: g));
    if (saved == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    final vehicle = context.watch<VehicleProvider>().find(_vehicleId);
    final canEdit = vehicle?.canEdit ?? false;
    final items = _items;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Geofence'),
        actions: [
          if (vehicle != null)
            IconButton(
              tooltip: 'Live map',
              icon: const Icon(Icons.map_outlined),
              onPressed: () => push(context, MapScreen(vehicleId: vehicle.id, vehicleName: vehicle.name)),
            ),
        ],
      ),
      floatingActionButton: canEdit
          ? FloatingActionButton.extended(
              onPressed: () => _openForm(),
              icon: const Icon(Icons.add_location_alt_outlined),
              label: const Text('Add geofence'),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
          children: [
            PageBody(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.vehicleId == null)
                    VehicleSelector(
                      value: _vehicleId,
                      onChanged: (v) {
                        setState(() {
                          _vehicleId = v;
                          _items = null;
                        });
                        _load();
                      },
                    ),
                  const SizedBox(height: 8),
                  if (items == null)
                    const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator()))
                  else if (items.isEmpty)
                    EmptyState(
                      icon: Icons.radar,
                      title: _vehicleId == null ? 'Add a vehicle first' : 'No geofences yet',
                      message: _vehicleId == null
                          ? null
                          : 'Draw a circle around home or work and get alerted when the vehicle enters or leaves it.',
                    )
                  else
                    for (final g in items) ...[
                      AppCard(
                        onTap: canEdit ? () => _openForm(g) : null,
                        padding: const EdgeInsets.fromLTRB(14, 8, 4, 8),
                        child: Row(
                          children: [
                            IconBubble(Icons.radar, color: g.active ? AppColors.primary : AppColors.textSecondary),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(g.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                                  Text(
                                    '${g.radiusMeters} m · ${g.lat.toStringAsFixed(5)}, ${g.lng.toStringAsFixed(5)}',
                                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                            Switch(value: g.active, onChanged: canEdit ? (v) => _toggle(g, v) : null),
                            if (canEdit)
                              IconButton(
                                tooltip: 'Delete',
                                icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                                onPressed: () => _delete(g),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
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
