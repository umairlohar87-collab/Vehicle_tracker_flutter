import 'dart:async';

import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../core/format.dart';
import '../core/nav.dart';
import '../core/theme.dart';
import '../models/geofence.dart';
import '../models/vehicle.dart';
import '../providers/notification_provider.dart';
import '../providers/vehicle_provider.dart';
import '../repositories/geofence_repo.dart';
import '../services/api_client.dart';
import '../widgets/common_widgets.dart';
import 'geofence/geofence_list_screen.dart';

/// "Where is my vehicle": live position from the backend, polled every 10 s,
/// with the vehicle's geofences drawn as circles.
///
/// With no [vehicleId] (Dashboard → Vehicle Map) it shows the last known
/// position of every vehicle instead.
class MapScreen extends StatefulWidget {
  final String? vehicleId;
  final String? vehicleName;

  const MapScreen({super.key, this.vehicleId, this.vehicleName});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  /// Karachi, used until a fix is known.
  static const LatLng _fallback = LatLng(24.8607, 67.0011);

  final _repo = GeofenceRepo();
  GoogleMapController? _controller;
  Timer? _timer;

  VehicleLocation? _location;
  List<Geofence> _geofences = [];
  bool _loading = true;
  bool _centeredOnce = false;

  bool get _single => widget.vehicleId != null;

  @override
  void initState() {
    super.initState();
    _poll();
    _timer = Timer.periodic(kLivePollInterval, (_) => _poll());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _poll() async {
    try {
      if (_single) {
        final results = await Future.wait([
          _repo.location(widget.vehicleId!),
          _repo.forVehicle(widget.vehicleId!),
        ]);
        if (!mounted) return;
        setState(() {
          _location = results[0] as VehicleLocation;
          _geofences = results[1] as List<Geofence>;
          _loading = false;
        });
      } else {
        await context.read<VehicleProvider>().load();
        if (!mounted) return;
        setState(() => _loading = false);
      }
      if (!_centeredOnce) {
        _centeredOnce = true;
        _recenter();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      if (e is! BackendUnreachableException) showSnack(context, apiErrorMessage(e), error: true);
    }
  }

  LatLng? get _target {
    final loc = _location;
    if (_single) return loc != null && loc.hasFix ? LatLng(loc.lat!, loc.lng!) : null;
    final withFix = context.read<VehicleProvider>().vehicles.where((v) => v.lastLat != null);
    return withFix.isEmpty ? null : LatLng(withFix.first.lastLat!, withFix.first.lastLng!);
  }

  void _recenter() {
    final t = _target;
    if (t != null) _controller?.animateCamera(CameraUpdate.newLatLngZoom(t, 15));
  }

  /// Demo: long-press the map to move the vehicle there. The backend
  /// evaluates geofences and sends GEOFENCE_ENTER / GEOFENCE_EXIT alerts.
  Future<void> _simulateMove(LatLng p) async {
    final v = context.read<VehicleProvider>().find(widget.vehicleId);
    if (v == null) return;
    final ok = await confirmDialog(
      context,
      title: 'Move vehicle here? (Demo)',
      message: 'Simulates a GPS fix at ${p.latitude.toStringAsFixed(5)}, ${p.longitude.toStringAsFixed(5)}. '
          'Geofence enter/exit alerts fire as for a real tracker.',
      confirmLabel: 'Move',
      destructive: false,
    );
    if (!ok || !mounted) return;
    try {
      await context.read<VehicleProvider>().simulateLocation(v, p.latitude, p.longitude);
      await _poll();
      if (!mounted) return;
      await context.read<NotificationProvider>().reload();
      if (mounted) showSnack(context, 'Simulated location sent');
    } catch (e) {
      if (mounted) showSnack(context, apiErrorMessage(e), error: true);
    }
  }

  Set<Marker> _markers(List<Vehicle> vehicles) {
    if (_single) {
      final loc = _location;
      if (loc == null || !loc.hasFix) return {};
      return {
        Marker(
          markerId: MarkerId(widget.vehicleId!),
          position: LatLng(loc.lat!, loc.lng!),
          infoWindow: InfoWindow(
            title: widget.vehicleName ?? 'Vehicle',
            snippet: '${loc.ignition ? 'Ignition on' : 'Ignition off'} · ${loc.speed.toStringAsFixed(0)} km/h',
          ),
        ),
      };
    }
    return {
      for (final v in vehicles.where((v) => v.lastLat != null))
        Marker(
          markerId: MarkerId(v.id!),
          position: LatLng(v.lastLat!, v.lastLng!),
          infoWindow: InfoWindow(
            title: '${v.name} · ${v.plate}',
            snippet: v.lastLocationAt == null ? null : 'Updated ${relativeTime(v.lastLocationAt!)}',
          ),
        ),
    };
  }

  Set<Circle> get _circles => {
        for (final g in _geofences)
          Circle(
            circleId: CircleId(g.id ?? g.name),
            center: LatLng(g.lat, g.lng),
            radius: g.radiusMeters.toDouble(),
            strokeWidth: 2,
            strokeColor: g.active ? AppColors.primary : AppColors.textSecondary,
            fillColor: (g.active ? AppColors.primary : AppColors.textSecondary).withValues(alpha: 0.12),
          ),
      };

  String get _status {
    if (_loading) return 'Locating…';
    if (_single) {
      final loc = _location;
      if (loc == null || !loc.hasFix) return 'No GPS fix received yet for this vehicle';
      final at = loc.at == null ? '' : ' · ${relativeTime(loc.at!)}';
      return '${loc.ignition ? 'Ignition on' : 'Ignition off'} · ${loc.speed.toStringAsFixed(0)} km/h$at · '
          '${_geofences.where((g) => g.active).length} active geofence(s)';
    }
    final n = context.read<VehicleProvider>().vehicles.where((v) => v.lastLat != null).length;
    return n == 0 ? 'No vehicle has reported a location yet' : '$n vehicle(s) on the map';
  }

  @override
  Widget build(BuildContext context) {
    final vehicles = context.watch<VehicleProvider>().vehicles;
    final start = _target ?? _fallback;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.vehicleName == null ? 'Vehicle Map' : '${widget.vehicleName} · Live'),
        actions: [
          if (_single)
            IconButton(
              tooltip: 'Geofences',
              icon: const Icon(Icons.radar),
              onPressed: () async {
                await push(context, GeofenceListScreen(vehicleId: widget.vehicleId));
                _poll();
              },
            ),
          IconButton(
            tooltip: 'Center on vehicle',
            icon: const Icon(Icons.my_location),
            onPressed: _recenter,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, size: 18, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '$_status${_single ? '\nLong-press the map to simulate a move (demo)' : ''}',
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: GoogleMap(
              initialCameraPosition: CameraPosition(target: start, zoom: 14),
              markers: _markers(vehicles),
              circles: _circles,
              myLocationButtonEnabled: false,
              onMapCreated: (controller) {
                _controller = controller;
                _recenter();
              },
              onLongPress: _single ? _simulateMove : null,
            ),
          ),
        ],
      ),
    );
  }
}
