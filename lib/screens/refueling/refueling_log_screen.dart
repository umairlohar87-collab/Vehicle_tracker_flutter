import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/nav.dart';
import '../../core/theme.dart';
import '../../models/refueling.dart';
import '../../providers/refresh.dart';
import '../../providers/refueling_provider.dart';
import '../../providers/vehicle_provider.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/vehicle_selector.dart';
import 'add_refueling_screen.dart';

class RefuelingLogScreen extends StatefulWidget {
  const RefuelingLogScreen({super.key});

  @override
  State<RefuelingLogScreen> createState() => _RefuelingLogScreenState();
}

class _RefuelingLogScreenState extends State<RefuelingLogScreen> {
  String? _vehicleId;

  @override
  Widget build(BuildContext context) {
    final all = context.watch<RefuelingProvider>().items;
    final vehicles = context.watch<VehicleProvider>();
    final items = _vehicleId == null ? all : all.where((r) => r.vehicleId == _vehicleId).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Refueling Log')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => push(context, AddRefuelingScreen(vehicleId: _vehicleId)),
        child: const Icon(Icons.add),
      ),
      body: RefreshIndicator(
        onRefresh: () => refreshAll(context),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
          children: [
            PageBody(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  VehicleSelector(value: _vehicleId, allowAll: true, onChanged: (v) => setState(() => _vehicleId = v)),
                  const SizedBox(height: 12),
                  if (items.isEmpty)
                    const EmptyState(icon: Icons.local_gas_station_outlined, title: 'No refuelings', message: 'Tap + to log a fill-up.')
                  else
                    for (final r in items) ...[
                      _RefuelTile(r: r, vehicleName: vehicles.find(r.vehicleId)?.name ?? '', canDelete: vehicles.find(r.vehicleId)?.canEdit ?? false),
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

class _RefuelTile extends StatelessWidget {
  final Refueling r;
  final String vehicleName;
  final bool canDelete;
  const _RefuelTile({required this.r, required this.vehicleName, required this.canDelete});

  @override
  Widget build(BuildContext context) {
    final d = r.distanceSincePrevious;
    final kpl = r.kmPerLiter;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const IconBubble(Icons.local_gas_station_outlined, color: AppColors.warning),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(money(r.totalCost), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                    Text('$vehicleName · ${dateLabel(r.date)}',
                        style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                  ],
                ),
              ),
              if (canDelete)
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert, color: AppColors.textSecondary),
                  onSelected: (_) async {
                    final ok = await confirmDialog(context, title: 'Delete refueling?', message: 'This cannot be undone.');
                    if (!ok || !context.mounted) return;
                    await context.read<RefuelingProvider>().delete(r.id!);
                    if (context.mounted) showSnack(context, 'Refueling deleted');
                  },
                  itemBuilder: (_) => const [PopupMenuItem(value: 'delete', child: Text('Delete'))],
                ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              Badge2(liters(r.liters)),
              Badge2('${money(r.pricePerLiter)}/L', color: AppColors.textSecondary),
              Badge2(km(r.odometer), color: AppColors.textSecondary),
              Badge2(d == null ? 'First fill-up' : '+${km(d)} since last', color: AppColors.success),
              if (kpl != null) Badge2('${decimal(kpl)} km/L', color: AppColors.success),
            ],
          ),
          if (r.station.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(children: [
              const Icon(Icons.place_outlined, size: 14, color: AppColors.textSecondary),
              const SizedBox(width: 4),
              Expanded(child: Text(r.station, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary))),
            ]),
          ],
        ],
      ),
    );
  }
}
