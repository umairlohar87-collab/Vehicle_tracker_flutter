import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../providers/expense_provider.dart';
import '../../repositories/report_repo.dart';
import '../../widgets/charts.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/vehicle_selector.dart';

class ExpenseSummaryScreen extends StatefulWidget {
  const ExpenseSummaryScreen({super.key});

  @override
  State<ExpenseSummaryScreen> createState() => _ExpenseSummaryScreenState();
}

class _ExpenseSummaryScreenState extends State<ExpenseSummaryScreen> {
  String? _vehicleId;

  @override
  Widget build(BuildContext context) {
    final all = context.watch<ExpenseProvider>().items;
    final items = _vehicleId == null ? all : all.where((e) => e.vehicleId == _vehicleId).toList();
    final byCat = ReportRepo.byCategory(items);
    final total = byCat.values.fold(0.0, (s, v) => s + v);

    return Scaffold(
      appBar: AppBar(title: const Text('Expense Summary')),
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
                  StatCard(label: 'Total expenses', value: money(total), icon: Icons.payments_outlined),
                  StatCard(label: 'Entries', value: '${items.length}', icon: Icons.receipt_long_outlined, color: AppColors.success),
                ]),
                const SizedBox(height: 16),
                ChartCard(title: 'By category', child: CategoryPie(data: byCat)),
                const SectionHeader('Category totals'),
                AppCard(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: byCat.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Text('No expenses yet.', style: TextStyle(color: AppColors.textSecondary)),
                        )
                      : Column(
                          children: [
                            for (final e in byCat.entries)
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(kExpenseIcons[e.key], size: 18, color: categoryColor(e.key)),
                                        const SizedBox(width: 8),
                                        Expanded(child: Text(capitalize(e.key), style: const TextStyle(fontWeight: FontWeight.w600))),
                                        Text(money(e.value), style: const TextStyle(fontWeight: FontWeight.w700)),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(4),
                                      child: LinearProgressIndicator(
                                        value: total == 0 ? 0 : e.value / total,
                                        minHeight: 6,
                                        color: categoryColor(e.key),
                                        backgroundColor: AppColors.border,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${(total == 0 ? 0 : e.value / total * 100).toStringAsFixed(1)}% · '
                                      '${items.where((x) => x.category == e.key).length} entries',
                                      style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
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
        ],
      ),
    );
  }
}
