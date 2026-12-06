import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/routes.dart';
import '../../core/theme.dart';
import '../../models/fleet_models.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_client.dart';
import '../../widgets/common_widgets.dart';

class VehicleDetailScreen extends StatefulWidget {
  final String vehicleId;

  const VehicleDetailScreen({super.key, required this.vehicleId});

  @override
  State<VehicleDetailScreen> createState() => _VehicleDetailScreenState();
}

class _VehicleDetailScreenState extends State<VehicleDetailScreen> {
  VehicleDetail? _vehicle;
  List<TrackPoint> _track = const [];
  LiveVehiclePosition? _livePos;
  IgnitionStatus? _ignition;
  bool _theftEnabled = true;
  bool _theftSaving = false;
  String? _engineSending; // 'on' | 'off'
  bool _loading = true;
  String? _error;
  GoogleMapController? _mapController;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final api = context.read<ApiClient>();
    setState(() {
      if (_vehicle == null) _loading = true;
      _error = null;
    });

    try {
      final res = await api.get('/api/v1/vehicles/${widget.vehicleId}');
      final detail = VehicleDetail.fromJson(
        (res['vehicle'] as Map<String, dynamic>?) ?? const {},
      );
      final pts = ((res['track'] as List<dynamic>?) ?? const [])
          .map((e) => TrackPoint.fromJson(e as Map<String, dynamic>))
          .toList();

      LiveVehiclePosition? liveMatch;
      try {
        final liveJson = await api.get('/api/v1/live');
        final allLive = ((liveJson['vehicles'] as List<dynamic>?) ?? const [])
            .map((e) => LiveVehiclePosition.fromJson(e as Map<String, dynamic>));
        for (final lv in allLive) {
          if (lv.id == widget.vehicleId) {
            liveMatch = lv;
            break;
          }
        }
      } catch (_) {
        // Fall back to track's newest coordinate if /api/v1/live fails.
      }

      IgnitionStatus? ign;
      try {
        final ignJson = await api.get('/api/vehicles/${widget.vehicleId}/ignition');
        ign = IgnitionStatus.fromJson(ignJson);
      } catch (_) {
        // Non-fatal if tracker ignition status cannot be fetched yet.
      }

      if (!mounted) return;
      setState(() {
        _vehicle = detail;
        _track = pts;
        _livePos = liveMatch;
        _ignition = ign;
        _theftEnabled = detail.theftAlertEnabled;
        _loading = false;
      });

      final target = _latestLatLng(liveMatch, pts);
      if (target != null && _mapController != null) {
        _mapController!.animateCamera(CameraUpdate.newLatLng(target));
      }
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

  LatLng? _latestLatLng(LiveVehiclePosition? live, List<TrackPoint> pts) {
    if (live != null) return LatLng(live.lat, live.lng);
    if (pts.isNotEmpty) return LatLng(pts.last.lat, pts.last.lng);
    return null;
  }

  Future<void> _toggleTheftAlert(bool enabled) async {
    final api = context.read<ApiClient>();
    final prev = _theftEnabled;
    // Optimistic UI update
    setState(() {
      _theftEnabled = enabled;
      _theftSaving = true;
    });

    try {
      await api.patch(
        '/api/vehicles/${widget.vehicleId}/theft-alert',
        body: {'enabled': enabled},
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _theftEnabled = prev);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Couldn't update theft alerts: $e")),
      );
    } finally {
      if (mounted) setState(() => _theftSaving = false);
    }
  }

  Future<void> _sendEngineCommand(String action) async {
    final api = context.read<ApiClient>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(action == 'off' ? 'Cut the engine?' : 'Restore the engine?'),
        content: Text(
          action == 'off'
              ? 'The tracker will cut the starter relay until restored.'
              : 'The vehicle will be able to start again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(action == 'off' ? 'Cut engine' : 'Restore'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _engineSending = action);
    try {
      await api.post(
        '/api/vehicles/${widget.vehicleId}/ignition',
        body: {'action': action},
        timeout: const Duration(seconds: 60),
      );
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _engineSending = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canWrite = context.watch<AuthProvider>().can('vehicle:write');
    final v = _vehicle;
    final theme = Theme.of(context);
    final latest = _latestLatLng(_livePos, _track);

    return Scaffold(
      appBar: AppBar(
        title: Text(v?.plate ?? 'Vehicle'),
        actions: [
          IconButton(
            tooltip: 'Refresh position',
            icon: const Icon(Icons.refresh),
            onPressed: _load,
          ),
        ],
      ),
      body: _loading && v == null
          ? const Center(child: CircularProgressIndicator())
          : _error != null && v == null
              ? ErrorRetryView(message: _error!, onRetry: _load)
              : v == null
                  ? ErrorRetryView(message: 'Vehicle not found.', onRetry: _load)
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              StatusBadge(
                                label: Formatters.humanize(v.status),
                                color: vehicleStatusColor(v.status),
                              ),
                              if (v.device != null)
                                StatusBadge(
                                  label:
                                      'Tracker ${Formatters.humanize(v.device!.status).toLowerCase()}',
                                  color: v.device!.status == 'ONLINE'
                                      ? AppColors.success
                                      : AppColors.warning,
                                )
                              else
                                const StatusBadge(
                                  label: 'No tracker',
                                  color: AppColors.lightTextSecondary,
                                ),
                              if (v.immobilizerLocked ||
                                  (_ignition?.immobilizerLocked ?? false))
                                const StatusBadge(
                                  label: 'Engine cut',
                                  color: AppColors.danger,
                                ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Live tracking Google Map
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Live position & track',
                                style: theme.textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              if (latest != null)
                                Text(
                                  _livePos != null
                                      ? '${Formatters.speed(_livePos!.speed)} · ${Formatters.relative(_livePos!.ts)}'
                                      : Formatters.relative(_track.last.ts),
                                  style: theme.textTheme.bodySmall,
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Card(
                            clipBehavior: Clip.antiAlias,
                            child: latest == null
                                ? const EmptyStateView(
                                    icon: Icons.map_outlined,
                                    title: 'No positions yet',
                                    subtitle:
                                        'Live map appears once the C32 tracker reports a GPS fix.',
                                  )
                                : Column(
                                    children: [
                                      SizedBox(
                                        height: 260,
                                        child: GoogleMap(
                                          initialCameraPosition: CameraPosition(
                                            target: latest,
                                            zoom: 15,
                                          ),
                                          onMapCreated: (c) => _mapController = c,
                                          myLocationButtonEnabled: false,
                                          markers: {
                                            Marker(
                                              markerId: MarkerId(v.id),
                                              position: latest,
                                              infoWindow: InfoWindow(
                                                title: v.plate,
                                                snippet: _livePos != null
                                                    ? '${Formatters.speed(_livePos!.speed)} · ${Formatters.relative(_livePos!.ts)}'
                                                    : 'Last fix ${Formatters.relative(_track.last.ts)}',
                                              ),
                                            ),
                                          },
                                          polylines: {
                                            if (_track.length > 1)
                                              Polyline(
                                                polylineId: PolylineId(
                                                  '${v.id}_track',
                                                ),
                                                points: _track
                                                    .map((p) => LatLng(p.lat, p.lng))
                                                    .toList(),
                                                width: 4,
                                                color: AppColors.info,
                                              ),
                                          },
                                        ),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 10,
                                        ),
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              '${latest.latitude.toStringAsFixed(5)}, ${latest.longitude.toStringAsFixed(5)}',
                                              style: theme.textTheme.bodySmall,
                                            ),
                                            Text(
                                              '${_track.length} track pts',
                                              style: theme.textTheme.bodySmall,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                          const SizedBox(height: 16),

                          // Security card: theft-alert Switch + engine cut/restore
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Security',
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(fontWeight: FontWeight.w700),
                                      ),
                                      if (_ignition != null)
                                        StatusBadge(
                                          label: _ignition!.immobilizerLocked
                                              ? 'Engine cut'
                                              : 'Engine allowed',
                                          color: _ignition!.immobilizerLocked
                                              ? AppColors.danger
                                              : AppColors.success,
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  SwitchListTile(
                                    contentPadding: EdgeInsets.zero,
                                    title: const Text('Theft alerts'),
                                    subtitle: Text(
                                      'Push a notification when ignition turns on.'
                                      '${v.lastIgnitionAt != null ? ' Last ignition ${Formatters.relative(v.lastIgnitionAt)}.' : ''}',
                                    ),
                                    value: _theftEnabled,
                                    onChanged: (!canWrite || _theftSaving)
                                        ? null
                                        : _toggleTheftAlert,
                                  ),
                                  if (_ignition != null &&
                                      _ignition!.hasDevice &&
                                      canWrite) ...[
                                    const Divider(),
                                    const SizedBox(height: 8),
                                    Wrap(
                                      spacing: 10,
                                      children: [
                                        FilledButton.icon(
                                          onPressed: (_engineSending != null ||
                                                  _ignition!.immobilizerLocked)
                                              ? null
                                              : () => _sendEngineCommand('off'),
                                          icon: const Icon(Icons.power_settings_new),
                                          label: Text(
                                            _engineSending == 'off'
                                                ? 'Cutting...'
                                                : 'Cut engine',
                                          ),
                                        ),
                                        OutlinedButton.icon(
                                          onPressed: (_engineSending != null ||
                                                  !_ignition!.immobilizerLocked)
                                              ? null
                                              : () => _sendEngineCommand('on'),
                                          icon: const Icon(Icons.play_arrow),
                                          label: Text(
                                            _engineSending == 'on'
                                                ? 'Restoring...'
                                                : 'Restore engine',
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          Text(
                            'Details',
                            style: theme.textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 8),
                          Card(
                            child: Column(
                              children: [
                                _specRow('Odometer', Formatters.odometer(v.odometer)),
                                const Divider(height: 1),
                                _specRow('Driver', v.driver?.name ?? '—'),
                                const Divider(height: 1),
                                _specRow('Fuel', v.fuelType ?? '—'),
                                const Divider(height: 1),
                                _specRow('VIN', v.vin ?? '—'),
                                const Divider(height: 1),
                                _specRow('Tracker IMEI', v.device?.imei ?? '—'),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),

                          Text(
                            'Recent trips',
                            style: theme.textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 8),
                          Card(
                            child: v.trips.isEmpty
                                ? const EmptyStateView(
                                    icon: Icons.route_outlined,
                                    title: 'No trips yet',
                                  )
                                : Column(
                                    children: [
                                      for (int i = 0; i < v.trips.length; i++) ...[
                                        if (i > 0) const Divider(height: 1),
                                        ListTile(
                                          title: Text(
                                            Formatters.dateTime(v.trips[i].startTs),
                                          ),
                                          subtitle: Text(
                                            '${Formatters.distance(v.trips[i].distanceM)} · ${Formatters.duration(v.trips[i].durationS)}',
                                          ),
                                          trailing: const Icon(Icons.chevron_right),
                                          onTap: () => context.pushNamed(
                                            AppRoutes.tripDetail,
                                            pathParameters: {'id': v.trips[i].id},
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

  Widget _specRow(String label, String value) {
    return ListTile(
      dense: true,
      title: Text(label),
      trailing: Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
    );
  }
}
