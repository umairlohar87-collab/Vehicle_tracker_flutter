import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/nav.dart';
import '../../core/theme.dart';
import '../../models/reminder.dart';
import '../../providers/refresh.dart';
import '../../providers/reminder_provider.dart';
import '../../providers/vehicle_provider.dart';
import '../../widgets/common_widgets.dart';
import '../reminders/reminder_form_screen.dart';

class ReminderTab extends StatelessWidget {
  const ReminderTab({super.key});

  @override
  Widget build(BuildContext context) {
    final rp = context.watch<ReminderProvider>();
    context.watch<VehicleProvider>(); // status depends on odometer
    final overdue = rp.withStatus(ReminderStatus.overdue);
    final upcoming = rp.withStatus(ReminderStatus.upcoming);
    final done = rp.withStatus(ReminderStatus.done);

    return RefreshIndicator(
      onRefresh: () => refreshAll(context),
      child: rp.items.isEmpty
          ? ListView(children: [
              EmptyState(
                icon: Icons.alarm_outlined,
                title: 'No reminders',
                message: 'Never miss an oil change, service or insurance renewal.',
                action: FilledButton.icon(
                  onPressed: () => push(context, const ReminderFormScreen()),
                  icon: const Icon(Icons.add),
                  label: const Text('Add reminder'),
                ),
              ),
            ])
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
              children: [
                PageBody(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _Group('Overdue', overdue, AppColors.danger),
                      _Group('Upcoming', upcoming, AppColors.primary),
                      _Group('Done', done, AppColors.success),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

class _Group extends StatelessWidget {
  final String title;
  final List<Reminder> items;
  final Color color;
  const _Group(this.title, this.items, this.color);

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 8),
          child: Row(children: [
            Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
            const SizedBox(width: 8),
            Text('$title (${items.length})', style: Theme.of(context).textTheme.titleMedium),
          ]),
        ),
        for (final r in items) ...[_ReminderCard(r: r, color: color), const SizedBox(height: 10)],
      ],
    );
  }
}

class _ReminderCard extends StatelessWidget {
  final Reminder r;
  final Color color;
  const _ReminderCard({required this.r, required this.color});

  @override
  Widget build(BuildContext context) {
    final v = context.watch<VehicleProvider>().find(r.vehicleId);
    final rp = context.read<ReminderProvider>();
    String due;
    if (r.dueDate != null) {
      final days = dateOnly(r.dueDate!).difference(dateOnly(DateTime.now())).inDays;
      final rel = r.isDone
          ? ''
          : days == 0
              ? ' · today'
              : days > 0
                  ? ' · in $days day${days == 1 ? '' : 's'}'
                  : ' · ${-days} day${days == -1 ? '' : 's'} ago';
      due = 'Due ${dateLabel(r.dueDate!)}$rel';
    } else {
      final left = (r.dueOdometer ?? 0) - (v?.odometer ?? 0);
      due = 'Due at ${km(r.dueOdometer ?? 0)}${r.isDone ? '' : left > 0 ? ' · ${km(left)} to go' : ' · reached'}';
    }

    return AppCard(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
      child: Row(
        children: [
          Checkbox(
            value: r.isDone,
            activeColor: AppColors.success,
            onChanged: (val) async {
              await rp.setDone(r, val ?? false);
              if (context.mounted) showSnack(context, val == true ? 'Marked as done' : 'Marked as not done');
            },
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(r.title,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      decoration: r.isDone ? TextDecoration.lineThrough : null,
                      color: r.isDone ? AppColors.textSecondary : AppColors.text,
                    )),
                const SizedBox(height: 2),
                Text('${r.type} · ${v?.name ?? ''}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                const SizedBox(height: 2),
                Text(due, style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, color: AppColors.textSecondary),
            onSelected: (action) async {
              if (action == 'done') {
                await rp.setDone(r, !r.isDone);
              } else if (action == 'delete') {
                final ok = await confirmDialog(context, title: 'Delete reminder?', message: '“${r.title}” will be removed.');
                if (ok) await rp.delete(r);
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'done', child: Text(r.isDone ? 'Mark as not done' : 'Mark as done')),
              const PopupMenuItem(value: 'delete', child: Text('Delete')),
            ],
          ),
        ],
      ),
    );
  }
}
