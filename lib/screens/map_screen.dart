import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import '../widgets/common_widgets.dart';

/// Displays a Google Map with a sample vehicle location marker.
class MapScreen extends StatefulWidget {
  final String? vehicleName;

  const MapScreen({super.key, this.vehicleName});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  static const LatLng _sampleLocation = LatLng(24.8607, 67.0011);
  GoogleMapController? _controller;

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  void _recenter() {
    _controller?.animateCamera(
      CameraUpdate.newCameraPosition(
        const CameraPosition(target: _sampleLocation, zoom: 14),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.vehicleName ?? 'Sample Vehicle Location';
    final markers = <Marker>{
      Marker(
        markerId: const MarkerId('sample_vehicle'),
        position: _sampleLocation,
        infoWindow: InfoWindow(
          title: label,
          snippet: 'Demo GPS coordinates (24.8607, 67.0011)',
        ),
      ),
    };

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.vehicleName == null ? 'Vehicle Map' : '${widget.vehicleName} · Map'),
        actions: [
          IconButton(
            tooltip: 'Center on marker',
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
                      'Map tiles require internet · Showing sample location for $label',
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: GoogleMap(
              initialCameraPosition: const CameraPosition(
                target: _sampleLocation,
                zoom: 14,
              ),
              markers: markers,
              myLocationButtonEnabled: false,
              onMapCreated: (controller) => _controller = controller,
            ),
          ),
        ],
      ),
    );
  }
}
