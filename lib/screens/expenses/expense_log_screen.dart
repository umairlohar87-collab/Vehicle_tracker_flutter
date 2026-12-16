import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/format.dart';
import '../../core/nav.dart';
import '../../core/theme.dart';
import '../../models/expense.dart';
import '../../providers/expense_provider.dart';
import '../../providers/refresh.dart';
import '../../providers/vehicle_provider.dart';
import '../../widgets/charts.dart' show categoryColor;
import '../../widgets/common_widgets.dart';
import '../../widgets/vehicle_selector.dart';
import 'add_expense_screen.dart';

class ExpenseLogScreen extends StatefulWidget {
  const ExpenseLogScreen({super.key});

  @override
  State<ExpenseLogScreen> createState() => _ExpenseLogScreenState();
}

class _ExpenseLogScreenState extends State<ExpenseLogScreen> {
  String? _vehicleId;
  String? _category;

  @override
  Widget build(BuildContext context) {
    final all = context.watch<ExpenseProvider>().items;
    final vehicles = context.watch<VehicleProvider>();
    final items = all
        .where((e) => _vehicleId == null || e.vehicleId == _vehicleId)
        .where((e) => _category == null || e.category == _category)
        .toList();
    final total = items.fold(0.0, (s, e) => s + e.amount);

    return Scaffold(
      appBar: AppBar(title: const Text('Expense Log')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => push(context, AddExpenseScreen(vehicleId: _vehicleId)),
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
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 40,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        _chip(null, 'All'),
                        for (final c in kExpenseCategories) _chip(c, capitalize(c)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text('${items.length} expense${items.length == 1 ? '' : 's'} · ${money(total)}',
                      style: const TextStyle(color: AppColors.textSecondary)),
                  const SizedBox(height: 10),
                  if (items.isEmpty)
                    const EmptyState(icon: Icons.receipt_long_outlined, title: 'No expenses', message: 'Nothing matches these filters.')
                  else
                    for (final e in items) ...[
                      _ExpenseTile(
                        e: e,
                        vehicleName: vehicles.find(e.vehicleId)?.name ?? '',
                        canDelete: vehicles.find(e.vehicleId)?.canEdit ?? false,
                      ),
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

  Widget _chip(String? value, String label) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: Text(label),
          selected: _category == value,
          showCheckmark: false,
          onSelected: (_) => setState(() => _category = value),
        ),
      );
}

class _ExpenseTile extends StatelessWidget {
  final Expense e;
  final String vehicleName;
  final bool canDelete;
  const _ExpenseTile({required this.e, required this.vehicleName, required this.canDelete});

  void _showReceipt(BuildContext context) {
    showDialog(
      context: context,
      builder: (c) => Dialog(
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            InteractiveViewer(
              child: Image.file(
                File(e.receiptPath!),
                errorBuilder: (_, _, _) => const Padding(padding: EdgeInsets.all(32), child: Text('Receipt image not found')),
              ),
            ),
            TextButton(onPressed: () => Navigator.pop(c), child: const Text('Close')),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final color = categoryColor(e.category);
    return AppCard(
      onTap: e.receiptPath != null ? () => _showReceipt(context) : null,
      padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
      child: Row(
        children: [
          IconBubble(kExpenseIcons[e.category] ?? Icons.receipt_long_outlined, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Text(capitalize(e.category), style: const TextStyle(fontWeight: FontWeight.w700)),
                  if (e.receiptPath != null) ...[
                    const SizedBox(width: 6),
                    const Icon(Icons.attach_file, size: 14, color: AppColors.textSecondary),
                  ],
                ]),
                Text('$vehicleName · ${dateLabel(e.date)}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                if (e.note.isNotEmpty)
                  Text(e.note, style: const TextStyle(fontSize: 13), maxLines: 2, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          Text(money(e.amount), style: const TextStyle(fontWeight: FontWeight.w700)),
          if (canDelete)
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert, color: AppColors.textSecondary),
              onSelected: (_) async {
                final ok = await confirmDialog(context, title: 'Delete expense?', message: 'This cannot be undone.');
                if (!ok || !context.mounted) return;
                await context.read<ExpenseProvider>().delete(e.id!);
                if (e.receiptPath != null) {
                  try {
                    await File(e.receiptPath!).delete();
                  } catch (_) {}
                }
                if (context.mounted) showSnack(context, 'Expense deleted');
              },
              itemBuilder: (_) => const [PopupMenuItem(value: 'delete', child: Text('Delete'))],
            )
          else
            const SizedBox(width: 12),
        ],
      ),
    );
  }
}
