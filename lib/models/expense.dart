import '_json.dart';

class Expense {
  final String? id;
  final String vehicleId;
  final String userId;
  final DateTime date;
  final String category;
  final double amount;
  final String note;

  /// Local path of the receipt photo on the device that recorded it.
  final String? receiptPath;

  const Expense({
    this.id,
    required this.vehicleId,
    required this.userId,
    required this.date,
    required this.category,
    required this.amount,
    required this.note,
    this.receiptPath,
  });

  factory Expense.fromJson(Map<String, dynamic> m) => Expense(
        id: m['id'] as String,
        vehicleId: m['vehicleId'] as String,
        userId: (m['userId'] as String?) ?? '',
        date: parseDate(m['date']),
        category: m['category'] as String,
        amount: toDouble(m['amount']),
        note: (m['note'] as String?) ?? '',
        receiptPath: m['receiptPath'] as String?,
      );

  Map<String, Object?> toJson() => {
        'vehicleId': vehicleId,
        'date': isoUtc(date),
        'category': category,
        'amount': amount,
        'note': note,
        'receiptPath': receiptPath,
      };
}
