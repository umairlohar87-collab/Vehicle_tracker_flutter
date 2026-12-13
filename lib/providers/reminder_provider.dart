import 'package:material_ui/material_ui.dart';

import '../core/format.dart';
import '../models/reminder.dart';
import '../models/vehicle.dart';
import '../repositories/reminder_repo.dart';
import '../services/notification_service.dart';

class ReminderProvider extends ChangeNotifier {
  final _repo = ReminderRepo();

  List<Reminder> items = [];
  List<int> _ids = [];
  Map<int, Vehicle> _vehicles = {};

  Future<void> load(List<int> vehicleIds, Map<int, Vehicle> vehicles) async {
    _ids = vehicleIds;
    _vehicles = vehicles;
    items = await _repo.listForVehicles(vehicleIds);
    notifyListeners();
    await _rescheduleAll();
  }

  Future<void> reload() => load(_ids, _vehicles);

  void clear() {
    items = [];
    _ids = [];
    notifyListeners();
  }

  ReminderStatus statusOf(Reminder r) => r.statusFor(_vehicles[r.vehicleId]?.odometer ?? 0);

  List<Reminder> withStatus(ReminderStatus s) => items.where((r) => statusOf(r) == s).toList();

  Future<void> add(Reminder r) async {
    final id = await _repo.insert(r);
    await reload();
    final saved = items.firstWhere((x) => x.id == id, orElse: () => r);
    await _schedule(saved, isNew: true);
  }

  Future<void> setDone(Reminder r, bool done) async {
    await _repo.setDone(r.id!, done);
    if (done) await NotificationService.cancelReminder(r.id!);
    await reload();
  }

  Future<void> delete(Reminder r) async {
    await NotificationService.cancelReminder(r.id!);
    await _repo.delete(r.id!);
    await reload();
  }

  Future<void> _schedule(Reminder r, {bool isNew = false}) async {
    if (r.id == null || r.isDone || r.dueDate == null) return;
    final v = _vehicles[r.vehicleId];
    await NotificationService.scheduleReminder(
      reminderId: r.id!,
      title: 'Reminder: ${r.title}',
      body: '${v?.name ?? 'Your vehicle'} — due ${dateLabel(r.dueDate!)}',
      due: r.dueDate!,
      isNew: isNew,
    );
  }

  /// Keeps OS-scheduled notifications in sync with the DB (idempotent: the
  /// notification id is derived from the reminder id).
  Future<void> _rescheduleAll() async {
    for (final r in items) {
      try {
        await _schedule(r);
      } catch (_) {
        // Scheduling is best-effort; the in-app list is the source of truth.
      }
    }
  }
}
