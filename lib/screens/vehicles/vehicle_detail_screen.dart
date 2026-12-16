import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/nav.dart';
import '../../core/theme.dart';
import '../../providers/expense_provider.dart';
import '../../providers/notification_provider.dart';
import '../../providers/refresh.dart';
import '../../providers/refueling_provider.dart';
import '../../providers/vehicle_provider.dart';
import '../../services/api_client.dart';
import '../../widgets/common_widgets.dart';
import '../expenses/add_expense_screen.dart';
import '../map_screen.dart';
import '../refueling/add_refueling_screen.dart';
import '../sharing/share_vehicle_form_screen.dart';
import '../tabs/dashboard_tab.dart' show AlertTile;
import 'vehicle_form_screen.dart';

class VehicleDetailScreen extends StatefulWidget {
  final String vehicleId;
  const VehicleDetailScreen({super.key, required this.vehicleId});

  @override
  State<VehicleDetailScreen> createState() => _VehicleDetailScreenState();
}

class _VehicleDetailScreenState extends State<VehicleDetailScreen> {
  bool _igniting = false;

  Future<void> _toggleTheft(bool value) async {
    final ok = await context.read<VehicleProvider>().setTheftAlert(widget.vehicleId, value);
    if (!mounted) return;
    showSnack(
      context,
      ok ? 'Theft alert ${value ? 'enabled' : 'disabled'}' : 'Could not update theft alert',
      error: !ok,
    );
  }

  Future<void> _simulateIgnition() async {
    final vp = context.read<VehicleProvider>();
    final v = vp.find(widget.vehicleId);
    if (v == null) return;
    setState(() => _igniting = true);
    try {
      await vp.simulateIgnition(v);
      if (!mounted) return;
      await context.read<NotificationProvider>().reload();
      if (!mounted) return;
      showSnack(context, 'Ignition alert recorded for ${v.name}');
    } catch (e) {
      if (mounted) showSnack(context, apiErrorMessage(e), error: true);
    } finally {
      if (mounted) setState(() => _igniting = false);
    }
  }

  Future<void> _delete() async {
    final vp = context.read<VehicleProvider>();
    final v = vp.find(widget.vehicleId);
    if (v == null) return;
    final ok = await confirmDialog(
      context,
      title: 'Delete ${v.name}?',
      message: 'All refuelings, expenses, reminders, alerts and shares for this vehicle will be permanently deleted.',
    );
    if (!ok || !mounted) return;
    final nav = Navigator.of(context);
    try {
      await vp.delete(v.id!);
    } catch (e) {
      if (mounted) showSnack(context, apiErrorMessage(e), error: true);
      return;
    }
    if (!mounted) return;
    await refreshAll(context);
    if (!mounted) return;
    showSnack(context, 'Vehicle deleted');
    nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    final v = context.watch<VehicleProvider>().find(widget.vehicleId);
    if (v == null) {
      return Scaffold(appBar: AppBar(), body: const EmptyState(icon: Icons.search_off, title: 'Vehicle not found'));
    }
    final fills = context.watch<RefuelingProvider>().items.where((r) => r.vehicleId == v.id).toList();
    final expenses = context.watch<ExpenseProvider>().items.where((e) => e.vehicleId == v.id).toList();
    final alerts = context.watch<NotificationProvider>().alerts.where((a) => a.vehicleId == v.id).take(3).toList();
    final fuelSpend = fills.fold(0.0, (s, r) => s + r.totalCost);
    final expSpend = expenses.fold(0.0, (s, e) => s + e.amount);
    final economies = fills.map((f) => f.kmPerLiter).whereType<double>().toList();
    final avgEconomy = economies.isEmpty ? null : economies.reduce((a, b) => a + b) / economies.length;

    return Scaffold(
      appBar: AppBar(
        title: Text(v.name),
        actions: [
          if (v.canEdit)
            IconButton(
              tooltip: 'Edit',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => push(context, VehicleFormScreen(vehicle: v)),
            ),
          if (v.isOwned)
            IconButton(tooltip: 'Delete', icon: const Icon(Icons.delete_outline, color: AppColors.danger), onPressed: _delete),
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
                  color: AppColors.primary,
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(kRadius)),
                        child: const Icon(Icons.directions_car_filled, color: Colors.white, size: 32),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(v.plate, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
                            Text('${v.year} · ${v.fuelType}${v.isOwned ? '' : ' · shared (${v.sharedRole})'}',
                                style: const TextStyle(color: Colors.white70)),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text('Odometer', style: TextStyle(color: Colors.white70, fontSize: 12)),
                          Text(km(v.odometer), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                AppCard(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    secondary: IconBubble(v.theftAlertEnabled ? Icons.shield : Icons.shield_outlined,
                        color: v.theftAlertEnabled ? AppColors.success : AppColors.textSecondary),
                    title: const Text('Theft alert', style: TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(v.theftAlertEnabled ? 'You will be alerted when this vehicle starts' : 'Alerts are off'),
                    value: v.theftAlertEnabled,
                    onChanged: v.canEdit ? _toggleTheft : null,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _igniting ? null : _simulateIgnition,
                        icon: const Icon(Icons.power_settings_new),
                        label: const Text('Simulate Ignition (Demo)'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.danger,
                          side: const BorderSide(color: AppColors.danger),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton.icon(
                      onPressed: () => push(context, MapScreen(vehicleId: v.id, vehicleName: v.name)),
                      icon: const Icon(Icons.map_outlined),
                      label: const Text('Map'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                StatGrid(children: [
                  StatCard(label: 'Fuel spend', value: money(fuelSpend), icon: Icons.local_gas_station_outlined, color: AppColors.warning),
                  StatCard(label: 'Other expenses', value: money(expSpend), icon: Icons.receipt_long_outlined, color: AppColors.success),
                  StatCard(label: 'Fill-ups', value: '${fills.length}', icon: Icons.water_drop_outlined),
                  StatCard(
                    label: 'Avg. economy',
                    value: avgEconomy == null ? '—' : '${decimal(avgEconomy)} km/L',
                    icon: Icons.eco_outlined,
                    color: AppColors.success,
                  ),
                ]),
                const SizedBox(height: 12),
                if (v.canEdit)
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => push(context, AddRefuelingScreen(vehicleId: v.id)),
                          icon: const Icon(Icons.local_gas_station, size: 18),
                          label: const Text('Refuel'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => push(context, AddExpenseScreen(vehicleId: v.id)),
                          icon: const Icon(Icons.add_card, size: 18),
                          label: const Text('Expense'),
                        ),
                      ),
                      if (v.isOwned) ...[
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => push(context, ShareVehicleFormScreen(vehicleId: v.id)),
                            icon: const Icon(Icons.share_outlined, size: 18),
                            label: const Text('Share'),
                          ),
                        ),
                      ],
                    ],
                  ),
                const SizedBox(height: 8),
                const SectionHeader('Recent alerts'),
                AppCard(
                  padding: alerts.isEmpty ? const EdgeInsets.all(16) : EdgeInsets.zero,
                  child: alerts.isEmpty
                      ? const Text('No alerts for this vehicle.', style: TextStyle(color: AppColors.textSecondary))
                      : Column(children: [for (final a in alerts) AlertTile(alert: a)]),
                ),
                const SectionHeader('Recent refuelings'),
                AppCard(
                  padding: fills.isEmpty ? const EdgeInsets.all(16) : const EdgeInsets.symmetric(vertical: 4),
                  child: fills.isEmpty
                      ? const Text('No refuelings yet.', style: TextStyle(color: AppColors.textSecondary))
                      : Column(
                          children: [
                            for (final f in fills.take(3))
                              ListTile(
                                leading: const IconBubble(Icons.local_gas_station_outlined, color: AppColors.warning),
                                title: Text('${liters(f.liters)} · ${money(f.totalCost)}'),
                                subtitle: Text('${dateLabel(f.date)} · ${km(f.odometer)}'),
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
