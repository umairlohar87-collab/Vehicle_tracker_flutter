import 'dart:io';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../providers/expense_provider.dart';
import '../../providers/refueling_provider.dart';
import '../../providers/vehicle_provider.dart';
import '../../repositories/report_repo.dart';
import '../../widgets/charts.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/month_year_picker.dart';
import '../../widgets/vehicle_selector.dart';

class MonthlyReportScreen extends StatefulWidget {
  const MonthlyReportScreen({super.key});

  @override
  State<MonthlyReportScreen> createState() => _MonthlyReportScreenState();
}

class _MonthlyReportScreenState extends State<MonthlyReportScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  String? _vehicleId;
  bool _sharing = false;

  void _shift(int delta) {
    final next = DateTime(_month.year, _month.month + delta);
    final now = DateTime.now();
    if (next.isAfter(DateTime(now.year, now.month))) return;
    setState(() => _month = next);
  }

  Future<void> _export(MonthlyReport report) async {
    setState(() => _sharing = true);
    try {
      final csv = ReportRepo.csv(report, context.read<VehicleProvider>().byId);
      final dir = await getTemporaryDirectory();
      final file = File(p.join(dir.path, 'vehicle-report-${DateFormat('yyyy-MM').format(_month)}.csv'));
      await file.writeAsString(csv);
      final summary = 'Vehicle Tracker — ${monthLabel(_month)}\n'
          'Fuel: ${money(report.fuelTotal)}\n'
          'Expenses: ${money(report.expenseTotal)}\n'
          'Total: ${money(report.totalCost)}\n'
          'Distance: ${km(report.kmDriven)}\n'
          'Cost/km: ${report.costPerKm == null ? '—' : money(report.costPerKm!)}';
      await SharePlus.instance.share(ShareParams(
        subject: 'Monthly report — ${monthLabel(_month)}',
        text: summary,
        files: [XFile(file.path, mimeType: 'text/csv')],
      ));
    } catch (e) {
      if (mounted) showSnack(context, 'Export failed: $e', error: true);
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final fills = context.watch<RefuelingProvider>().items.where((r) => _vehicleId == null || r.vehicleId == _vehicleId).toList();
    final exps = context.watch<ExpenseProvider>().items.where((e) => _vehicleId == null || e.vehicleId == _vehicleId).toList();
    final report = ReportRepo.monthly(_month, fills, exps);
    final now = DateTime.now();
    final isCurrent = _month.year == now.year && _month.month == now.month;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Monthly Report'),
        actions: [
          IconButton(
            tooltip: 'Export / share',
            onPressed: _sharing ? null : () => _export(report),
            icon: const Icon(Icons.ios_share),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          PageBody(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppCard(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                  child: Row(
                    children: [
                      IconButton(icon: const Icon(Icons.chevron_left), onPressed: () => _shift(-1)),
                      Expanded(
                        child: TextButton.icon(
                          onPressed: () async {
                            final picked = await showMonthYearPicker(context, _month);
                            if (picked != null) setState(() => _month = picked);
                          },
                          icon: const Icon(Icons.calendar_month_outlined),
                          label: Text(monthLabel(_month), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                        ),
                      ),
                      IconButton(icon: const Icon(Icons.chevron_right), onPressed: isCurrent ? null : () => _shift(1)),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                VehicleSelector(value: _vehicleId, allowAll: true, onChanged: (v) => setState(() => _vehicleId = v)),
                const SizedBox(height: 12),
                StatGrid(children: [
                  StatCard(label: 'Fuel', value: money(report.fuelTotal), icon: Icons.local_gas_station_outlined, color: AppColors.warning),
                  StatCard(label: 'Expenses', value: money(report.expenseTotal), icon: Icons.receipt_long_outlined, color: AppColors.success),
                  StatCard(label: 'Distance', value: km(report.kmDriven), icon: Icons.route_outlined),
                  StatCard(
                    label: 'Cost per km',
                    value: report.costPerKm == null ? '—' : money(report.costPerKm!),
                    icon: Icons.calculate_outlined,
                    color: AppColors.danger,
                  ),
                ]),
                const SizedBox(height: 12),
                AppCard(
                  child: Column(
                    children: [
                      InfoRow('Total cost', money(report.totalCost), valueColor: AppColors.primary),
                      InfoRow('Fuel purchased', liters(report.litersTotal)),
                      InfoRow('Fill-ups', '${report.fillCount}'),
                      InfoRow('Expense entries', '${report.expenseCount}'),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                ChartCard(
                  title: 'Daily spend',
                  subtitle: 'Fuel + expenses per day',
                  child: SimpleBarChart(
                    points: [for (var i = 0; i < report.dailySpend.length; i++) ('${i + 1}', report.dailySpend[i])],
                    labelEvery: 5,
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _sharing ? null : () => _export(report),
                  icon: const Icon(Icons.ios_share),
                  label: const Text('Export report (CSV)'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
