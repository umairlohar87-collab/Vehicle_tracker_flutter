import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../models/geofence.dart';
import '../../providers/vehicle_provider.dart';
import '../../repositories/geofence_repo.dart';
import '../../services/api_client.dart';
import '../../widgets/common_widgets.dart';

/// Add (geofence == null) or edit a circular geofence. Tap the map to set the
/// centre; the slider sets the radius.
class GeofenceFormScreen extends StatefulWidget {
  final String vehicleId;
  final Geofence? geofence;
  const GeofenceFormScreen({super.key, required this.vehicleId, this.geofence});

  @override
  State<GeofenceFormScreen> createState() => _GeofenceFormScreenState();
}

class _GeofenceFormScreenState extends State<GeofenceFormScreen> {
  static const LatLng _fallback = LatLng(24.8607, 67.0011);
  static const double _minRadius = 50;
  static const double _maxRadius = 5000;

  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.geofence?.name);
  late LatLng _center;
  late double _radius = (widget.geofence?.radiusMeters ?? 200).toDouble().clamp(_minRadius, _maxRadius);
  late bool _active = widget.geofence?.active ?? true;
  bool _busy = false;

  bool get _editing => widget.geofence != null;

  @override
  void initState() {
    super.initState();
    final g = widget.geofence;
    final v = context.read<VehicleProvider>().find(widget.vehicleId);
    _center = g != null
        ? LatLng(g.lat, g.lng)
        : (v?.lastLat != null ? LatLng(v!.lastLat!, v.lastLng!) : _fallback);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final g = Geofence(
      id: widget.geofence?.id,
      vehicleId: widget.vehicleId,
      name: _name.text.trim(),
      lat: _center.latitude,
      lng: _center.longitude,
      radiusMeters: _radius.round(),
      active: _active,
    );
    try {
      final repo = GeofenceRepo();
      if (_editing) {
        await repo.update(g);
      } else {
        await repo.create(g);
      }
      if (!mounted) return;
      showSnack(context, _editing ? 'Geofence updated' : 'Geofence created');
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      showSnack(context, apiErrorMessage(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_editing ? 'Edit geofence' : 'Add geofence')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            PageBody(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppCard(
                    padding: EdgeInsets.zero,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(kRadius),
                      child: SizedBox(
                        height: 280,
                        child: GoogleMap(
                          initialCameraPosition: CameraPosition(target: _center, zoom: 15),
                          onTap: (p) => setState(() => _center = p),
                          myLocationButtonEnabled: false,
                          markers: {Marker(markerId: const MarkerId('center'), position: _center)},
                          circles: {
                            Circle(
                              circleId: const CircleId('preview'),
                              center: _center,
                              radius: _radius,
                              strokeWidth: 2,
                              strokeColor: AppColors.primary,
                              fillColor: AppColors.primary.withValues(alpha: 0.15),
                            ),
                          },
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Tap the map to set the centre · ${_center.latitude.toStringAsFixed(5)}, ${_center.longitude.toStringAsFixed(5)}',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 12),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextFormField(
                          controller: _name,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(labelText: 'Name', hintText: 'e.g. Home', prefixIcon: Icon(Icons.label_outline)),
                          validator: (v) => (v ?? '').trim().isEmpty ? 'Enter a name' : null,
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            const Text('Radius', style: TextStyle(fontWeight: FontWeight.w600)),
                            const Spacer(),
                            Text('${_radius.round()} m', style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary)),
                          ],
                        ),
                        Slider(
                          value: _radius,
                          min: _minRadius,
                          max: _maxRadius,
                          divisions: ((_maxRadius - _minRadius) / 50).round(),
                          label: '${_radius.round()} m',
                          onChanged: (v) => setState(() => _radius = v),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Active', style: TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: const Text('Send enter / exit alerts for this area'),
                          value: _active,
                          onChanged: (v) => setState(() => _active = v),
                        ),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: _busy ? null : _save,
                          child: Text(_editing ? 'Save changes' : 'Create geofence'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
