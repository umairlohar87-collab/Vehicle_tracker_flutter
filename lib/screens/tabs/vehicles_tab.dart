import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/nav.dart';
import '../../core/theme.dart';
import '../../models/vehicle.dart';
import '../../providers/refresh.dart';
import '../../providers/vehicle_provider.dart';
import '../../widgets/common_widgets.dart';
import '../vehicles/vehicle_detail_screen.dart';
import '../vehicles/vehicle_form_screen.dart';

class VehiclesTab extends StatelessWidget {
  const VehiclesTab({super.key});

  @override
  Widget build(BuildContext context) {
    final vp = context.watch<VehicleProvider>();
    return RefreshIndicator(
      onRefresh: () => refreshAll(context),
      child: vp.vehicles.isEmpty
          ? ListView(children: [
              EmptyState(
                icon: Icons.directions_car_outlined,
                title: vp.loading ? 'Loading…' : 'No vehicles yet',
                message: 'Add your first vehicle to start tracking fuel and expenses.',
                action: FilledButton.icon(
                  onPressed: () => push(context, const VehicleFormScreen()),
                  icon: const Icon(Icons.add),
                  label: const Text('Add vehicle'),
                ),
              ),
            ])
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
              itemCount: vp.vehicles.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, i) => PageBody(child: VehicleCard(vehicle: vp.vehicles[i])),
            ),
    );
  }
}

class VehicleCard extends StatelessWidget {
  final Vehicle vehicle;
  const VehicleCard({super.key, required this.vehicle});

  @override
  Widget build(BuildContext context) {
    final v = vehicle;
    return AppCard(
      onTap: () => push(context, VehicleDetailScreen(vehicleId: v.id!)),
      child: Row(
        children: [
          const IconBubble(Icons.directions_car_filled, size: 52),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(v.name,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16), overflow: TextOverflow.ellipsis),
                    ),
                    if (!v.isOwned) ...[const SizedBox(width: 6), Badge2('Shared · ${v.sharedRole}')],
                  ],
                ),
                const SizedBox(height: 2),
                Text('${v.plate} · ${v.year} · ${v.fuelType}', style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.speed, size: 16, color: AppColors.textSecondary),
                    const SizedBox(width: 4),
                    Text(km(v.odometer), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    const SizedBox(width: 12),
                    Icon(v.theftAlertEnabled ? Icons.shield : Icons.shield_outlined,
                        size: 16, color: v.theftAlertEnabled ? AppColors.success : AppColors.textSecondary),
                    const SizedBox(width: 4),
                    Text(v.theftAlertEnabled ? 'Theft alert on' : 'Theft alert off',
                        style: TextStyle(fontSize: 12, color: v.theftAlertEnabled ? AppColors.success : AppColors.textSecondary)),
                  ],
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.textSecondary),
        ],
      ),
    );
  }
}
