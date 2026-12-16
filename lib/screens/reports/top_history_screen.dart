import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../providers/expense_provider.dart';
import '../../providers/refueling_provider.dart';
import '../../providers/vehicle_provider.dart';
import '../../repositories/report_repo.dart';
import '../../widgets/charts.dart' show categoryColor;
import '../../widgets/common_widgets.dart';

class TopHistoryScreen extends StatelessWidget {
  const TopHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vehicles = context.watch<VehicleProvider>();
    final refuelings = context.watch<RefuelingProvider>().items;
    final expenses = context.watch<ExpenseProvider>().items;
    final topExp = ReportRepo.topExpenses(expenses);
    final topFills = ReportRepo.topFills(refuelings);
    final topTrips = ReportRepo.topTrips(refuelings);
    String vName(String id) => vehicles.find(id)?.name ?? '';

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Top History'),
          bottom: const TabBar(
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.textSecondary,
            indicatorColor: AppColors.primary,
            tabs: [Tab(text: 'Expenses'), Tab(text: 'Fuel fills'), Tab(text: 'Trips')],
          ),
        ),
        body: TabBarView(
          children: [
            _RankList(
              emptyIcon: Icons.receipt_long_outlined,
              emptyTitle: 'No expenses yet',
              children: [
                for (final e in topExp)
                  _RankRow(
                    icon: kExpenseIcons[e.category] ?? Icons.receipt_long_outlined,
                    color: categoryColor(e.category),
                    title: '${capitalize(e.category)} · ${vName(e.vehicleId)}',
                    subtitle: '${dateLabel(e.date)}${e.note.isEmpty ? '' : ' · ${e.note}'}',
                    value: money(e.amount),
                  ),
              ],
            ),
            _RankList(
              emptyIcon: Icons.local_gas_station_outlined,
              emptyTitle: 'No fill-ups yet',
              children: [
                for (final r in topFills)
                  _RankRow(
                    icon: Icons.local_gas_station_outlined,
                    color: AppColors.warning,
                    title: '${liters(r.liters)} · ${vName(r.vehicleId)}',
                    subtitle: '${dateLabel(r.date)}${r.station.isEmpty ? '' : ' · ${r.station}'}',
                    value: money(r.totalCost),
                  ),
              ],
            ),
            _RankList(
              emptyIcon: Icons.route_outlined,
              emptyTitle: 'No trips yet',
              emptyMessage: 'Trips are measured by odometer between consecutive fill-ups.',
              children: [
                for (final t in topTrips)
                  _RankRow(
                    icon: Icons.route_outlined,
                    color: AppColors.success,
                    title: vName(t.vehicleId),
                    subtitle: '${dateLabel(t.from)} → ${dateLabel(t.to)}\n${km(t.startOdometer)} → ${km(t.endOdometer)}',
                    value: km(t.distance),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RankList extends StatelessWidget {
  final List<Widget> children;
  final IconData emptyIcon;
  final String emptyTitle;
  final String? emptyMessage;
  const _RankList({required this.children, required this.emptyIcon, required this.emptyTitle, this.emptyMessage});

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return EmptyState(icon: emptyIcon, title: emptyTitle, message: emptyMessage);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        PageBody(
          child: Column(
            children: [
              for (var i = 0; i < children.length; i++) ...[
                Row(
                  children: [
                    SizedBox(
                      width: 28,
                      child: Text('#${i + 1}',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: i == 0 ? AppColors.warning : AppColors.textSecondary,
                          )),
                    ),
                    Expanded(child: children[i]),
                  ],
                ),
                const SizedBox(height: 10),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _RankRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final String value;
  const _RankRow({required this.icon, required this.color, required this.title, required this.subtitle, required this.value});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          IconBubble(icon, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis),
                Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}
