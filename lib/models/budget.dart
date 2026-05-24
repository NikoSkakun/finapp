enum BudgetPeriod {
  weekly,
  monthly,
  yearly;

  String get label => switch (this) {
        BudgetPeriod.weekly => 'Weekly',
        BudgetPeriod.monthly => 'Monthly',
        BudgetPeriod.yearly => 'Yearly',
      };
}

class Budget {
  Budget({
    required this.id,
    required this.categoryId,
    required this.amount,
    required this.period,
    required this.startDate,
  });

  final String id;
  final String categoryId;
  final double amount;
  final BudgetPeriod period;
  final DateTime startDate;

  Map<String, Object?> toMap() => {
        'id': id,
        'category_id': categoryId,
        'amount': amount,
        'period': period.name,
        'start_date': startDate.millisecondsSinceEpoch,
      };

  factory Budget.fromMap(Map<String, Object?> m) => Budget(
        id: m['id']! as String,
        categoryId: m['category_id']! as String,
        amount: (m['amount']! as num).toDouble(),
        period: BudgetPeriod.values.firstWhere((e) => e.name == m['period']),
        startDate:
            DateTime.fromMillisecondsSinceEpoch(m['start_date']! as int),
      );
}
