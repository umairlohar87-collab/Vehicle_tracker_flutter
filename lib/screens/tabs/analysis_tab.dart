import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../providers/expense_provider.dart';
import '../../providers/refresh.dart';
import '../../providers/refueling_provider.dart';
import '../../repositories/report_repo.dart';
import '../../widgets/charts.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/vehicle_selector.dart';

class AnalysisTab extends StatefulWidget {
  const AnalysisTab({super.key});

  @override
  State<AnalysisTab> createState() => _AnalysisTabState();
}

class _AnalysisTabState extends State<AnalysisTab> {
  String? _vehicleId;

  @override
  Widget build(BuildContext context) {
    final fills = context.watch<RefuelingProvider>().items.where((r) => _vehicleId == null || r.vehicleId == _vehicleId).toList();
    final exps = context.watch<ExpenseProvider>().items.where((e) => _vehicleId == null || e.vehicleId == _vehicleId).toList();

    final monthly = ReportRepo.monthlyFuel(fills);
    final byCat = ReportRepo.byCategory(exps);
    final mileage = fills.where((r) => r.kmPerLiter != null).toList()..sort((a, b) => a.date.compareTo(b.date));
    final avgKpl = mileage.isEmpty ? null : mileage.map((r) => r.kmPerLiter!).reduce((a, b) => a + b) / mileage.length;
    final sixMonthFuel = monthly.fold(0.0, (s, m) => s + m.$2);
    final dfmt = DateFormat('d/M');

    return RefreshIndicator(
      onRefresh: () => refreshAll(context),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          PageBody(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                VehicleSelector(value: _vehicleId, allowAll: true, onChanged: (v) => setState(() => _vehicleId = v)),
                const SizedBox(height: 12),
                StatGrid(children: [
                  StatCard(label: 'Fuel · last 6 months', value: money(sixMonthFuel), icon: Icons.local_gas_station_outlined, color: AppColors.warning),
                  StatCard(
                    label: 'Avg. economy',
                    value: avgKpl == null ? '—' : '${decimal(avgKpl)} km/L',
                    icon: Icons.eco_outlined,
                    color: AppColors.success,
                  ),
                ]),
                const SizedBox(height: 16),
                ChartCard(
                  title: 'Monthly fuel cost',
                  subtitle: 'Last 6 months',
                  child: SimpleBarChart(points: [for (final m in monthly) (shortMonth(m.$1), m.$2)]),
                ),
                const SizedBox(height: 16),
                ChartCard(title: 'Expenses by category', child: CategoryPie(data: byCat)),
                const SizedBox(height: 16),
                ChartCard(
                  title: 'Mileage trend',
                  subtitle: 'km per liter at each fill-up',
                  child: SimpleLineChart(
                    points: [for (final r in mileage) (dfmt.format(r.date), double.parse(r.kmPerLiter!.toStringAsFixed(2)))],
                    color: AppColors.success,
                    format: (v) => '${decimal(v)} km/L',
                    labelEvery: (mileage.length / 6).ceil().clamp(1, 1000),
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
