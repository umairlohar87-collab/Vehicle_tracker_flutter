import '../core/format.dart';
import '_json.dart';

enum ReminderStatus { overdue, upcoming, done }

class Reminder {
  final String? id;
  final String vehicleId;
  final String userId;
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

  factory Reminder.fromJson(Map<String, dynamic> m) => Reminder(
        id: m['id'] as String,
        vehicleId: m['vehicleId'] as String,
        userId: (m['userId'] as String?) ?? '',
        title: m['title'] as String,
        type: m['type'] as String,
        dueDate: parseDateOrNull(m['dueDate']),
        dueOdometer: toDoubleOrNull(m['dueOdometer']),
        isDone: (m['isDone'] as bool?) ?? false,
        createdAt: parseDate(m['createdAt']),
      );

  Map<String, Object?> toJson() => {
        'vehicleId': vehicleId,
        'title': title,
        'type': type,
        'dueDate': dueDate == null ? null : isoUtc(dueDate!),
        'dueOdometer': dueOdometer,
      };
}
