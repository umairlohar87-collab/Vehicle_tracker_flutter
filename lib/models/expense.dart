class Expense {
  final int? id;
  final int vehicleId;
  final int userId;
  final DateTime date;
  final String category;
  final double amount;
  final String note;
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

  factory Expense.fromMap(Map<String, Object?> m) => Expense(
        id: m['id'] as int,
        vehicleId: m['vehicle_id'] as int,
        userId: m['user_id'] as int,
        date: DateTime.fromMillisecondsSinceEpoch(m['date'] as int),
        category: m['category'] as String,
        amount: (m['amount'] as num).toDouble(),
        note: (m['note'] as String?) ?? '',
        receiptPath: m['receipt_path'] as String?,
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'vehicle_id': vehicleId,
        'user_id': userId,
        'date': date.millisecondsSinceEpoch,
        'category': category,
        'amount': amount,
        'note': note,
        'receipt_path': receiptPath,
      };
}
