import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/vehicle_provider.dart';

/// Dropdown of the user's vehicles. With [allowAll], null means "All vehicles".
class VehicleSelector extends StatelessWidget {
  final String? value;
  final ValueChanged<String?> onChanged;
  final bool allowAll;
  final bool editableOnly;
  final String label;

  const VehicleSelector({
    super.key,
    required this.value,
    required this.onChanged,
    this.allowAll = false,
    this.editableOnly = false,
    this.label = 'Vehicle',
  });

  @override
  Widget build(BuildContext context) {
    final vehicles = context.watch<VehicleProvider>().vehicles.where((v) => !editableOnly || v.canEdit).toList();
    final valid = vehicles.any((v) => v.id == value) ? value : null;
    return DropdownButtonFormField<String?>(
      initialValue: valid,
      key: ValueKey('vehicle-selector-$valid-${vehicles.length}'),
      isExpanded: true,
      decoration: InputDecoration(labelText: label, prefixIcon: const Icon(Icons.directions_car_outlined)),
      validator: allowAll ? null : (v) => v == null ? 'Select a vehicle' : null,
      items: [
        if (allowAll) const DropdownMenuItem<String?>(value: null, child: Text('All vehicles')),
        for (final v in vehicles)
          DropdownMenuItem<String?>(value: v.id, child: Text('${v.name} · ${v.plate}', overflow: TextOverflow.ellipsis)),
      ],
      onChanged: onChanged,
    );
  }
}
