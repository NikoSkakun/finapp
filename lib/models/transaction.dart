enum TxType { expense, income, transfer }

class Tx {
  Tx({
    required this.id,
    required this.type,
    required this.amount,
    required this.accountId,
    required this.date,
    this.categoryId,
    this.toAccountId,
    this.note,
    this.payee,
    this.createdAt,
  });

  final String id;
  final TxType type;
  /// Always positive. Sign is derived from [type].
  final double amount;
  final String accountId;
  final String? categoryId;
  final String? toAccountId;
  final DateTime date;
  final String? note;
  final String? payee;
  final DateTime? createdAt;

  Tx copyWith({
    TxType? type,
    double? amount,
    String? accountId,
    String? categoryId,
    String? toAccountId,
    DateTime? date,
    String? note,
    String? payee,
  }) =>
      Tx(
        id: id,
        type: type ?? this.type,
        amount: amount ?? this.amount,
        accountId: accountId ?? this.accountId,
        categoryId: categoryId ?? this.categoryId,
        toAccountId: toAccountId ?? this.toAccountId,
        date: date ?? this.date,
        note: note ?? this.note,
        payee: payee ?? this.payee,
        createdAt: createdAt,
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'type': type.name,
        'amount': amount,
        'account_id': accountId,
        'category_id': categoryId,
        'to_account_id': toAccountId,
        'date': date.millisecondsSinceEpoch,
        'note': note,
        'payee': payee,
        'created_at': (createdAt ?? DateTime.now()).millisecondsSinceEpoch,
      };

  factory Tx.fromMap(Map<String, Object?> m) => Tx(
        id: m['id']! as String,
        type: TxType.values.firstWhere((e) => e.name == m['type']),
        amount: (m['amount']! as num).toDouble(),
        accountId: m['account_id']! as String,
        categoryId: m['category_id'] as String?,
        toAccountId: m['to_account_id'] as String?,
        date: DateTime.fromMillisecondsSinceEpoch(m['date']! as int),
        note: m['note'] as String?,
        payee: m['payee'] as String?,
        createdAt: m['created_at'] == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(m['created_at']! as int),
      );
}
