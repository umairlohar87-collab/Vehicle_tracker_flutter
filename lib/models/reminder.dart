import '../core/format.dart';

enum ReminderStatus { overdue, upcoming, done }

class Reminder {
  final int? id;
  final int vehicleId;
  final int userId;
  final String title;
  final String type;
  final DateTime? dueDate;
  final double? dueOdometer;
  final bool isDone;
  final DateTime createdAt;

  const Reminder({
    this.id,
    required this.vehicleId,
    required this.userId,
    required this.title,
    required this.type,
    this.dueDate,
    this.dueOdometer,
    this.isDone = false,
    required this.createdAt,
  });

  /// [currentOdometer] is the vehicle's current reading, used for
  /// odometer-based reminders.
  ReminderStatus statusFor(double currentOdometer) {
    if (isDone) return ReminderStatus.done;
    final today = dateOnly(DateTime.now());
    if (dueDate != null && dueDate!.isBefore(today)) return ReminderStatus.overdue;
    if (dueOdometer != null && currentOdometer >= dueOdometer!) return ReminderStatus.overdue;
    return ReminderStatus.upcoming;
  }

  factory Reminder.fromMap(Map<String, Object?> m) => Reminder(
        id: m['id'] as int,
        vehicleId: m['vehicle_id'] as int,
        userId: m['user_id'] as int,
        title: m['title'] as String,
        type: m['type'] as String,
        dueDate: m['due_date'] == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(m['due_date'] as int),
        dueOdometer: (m['due_odometer'] as num?)?.toDouble(),
        isDone: (m['is_done'] as int) == 1,
        createdAt: DateTime.fromMillisecondsSinceEpoch(m['created_at'] as int),
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'vehicle_id': vehicleId,
        'user_id': userId,
        'title': title,
        'type': type,
        'due_date': dueDate?.millisecondsSinceEpoch,
        'due_odometer': dueOdometer,
        'is_done': isDone ? 1 : 0,
        'created_at': createdAt.millisecondsSinceEpoch,
      };
}
