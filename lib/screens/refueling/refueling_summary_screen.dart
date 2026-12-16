import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../providers/refueling_provider.dart';
import '../../widgets/charts.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/vehicle_selector.dart';

class RefuelingSummaryScreen extends StatefulWidget {
  const RefuelingSummaryScreen({super.key});

  @override
  State<RefuelingSummaryScreen> createState() => _RefuelingSummaryScreenState();
}

class _RefuelingSummaryScreenState extends State<RefuelingSummaryScreen> {
  String? _vehicleId;

  @override
  Widget build(BuildContext context) {
    final all = context.watch<RefuelingProvider>().items;
    final items = (_vehicleId == null ? all : all.where((r) => r.vehicleId == _vehicleId).toList())
      ..sort((a, b) => a.date.compareTo(b.date));

    final cost = items.fold(0.0, (s, r) => s + r.totalCost);
    final litersTotal = items.fold(0.0, (s, r) => s + r.liters);
    final distance = items.fold(0.0, (s, r) => s + (r.distanceSincePrevious ?? 0));
    final economies = items.map((r) => r.kmPerLiter).whereType<double>().toList();
    final avgKpl = economies.isEmpty ? null : economies.reduce((a, b) => a + b) / economies.length;
    final avgPrice = litersTotal > 0 ? cost / litersTotal : null;
    final fmt = DateFormat('d/M');

    return Scaffold(
      appBar: AppBar(title: const Text('Refueling Summary')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          PageBody(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                VehicleSelector(value: _vehicleId, allowAll: true, onChanged: (v) => setState(() => _vehicleId = v)),
                const SizedBox(height: 12),
                StatGrid(children: [
                  StatCard(label: 'Total spent', value: money(cost), icon: Icons.payments_outlined),
                  StatCard(label: 'Total fuel', value: liters(litersTotal), icon: Icons.water_drop_outlined, color: AppColors.warning),
                  StatCard(label: 'Fill-ups', value: '${items.length}', icon: Icons.local_gas_station_outlined, color: AppColors.success),
                  StatCard(label: 'Distance tracked', value: km(distance), icon: Icons.route_outlined, color: AppColors.primary),
                  StatCard(
                    label: 'Avg. price / L',
                    value: avgPrice == null ? '—' : money(avgPrice),
                    icon: Icons.sell_outlined,
                    color: AppColors.warning,
                  ),
                  StatCard(
                    label: 'Avg. economy',
                    value: avgKpl == null ? '—' : '${decimal(avgKpl)} km/L',
                    icon: Icons.eco_outlined,
                    color: AppColors.success,
                  ),
                ]),
                const SizedBox(height: 16),
                ChartCard(
                  title: 'Cost over time',
                  subtitle: 'Each point is one fill-up',
                  child: SimpleLineChart(
                    points: [for (final r in items) (fmt.format(r.date), r.totalCost)],
                    labelEvery: (items.length / 6).ceil().clamp(1, 1000),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
