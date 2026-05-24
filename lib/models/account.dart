enum AccountType {
  cash,
  bank,
  card,
  savings,
  investment,
  loan;

  String get label => switch (this) {
        AccountType.cash => 'Cash',
        AccountType.bank => 'Bank',
        AccountType.card => 'Card',
        AccountType.savings => 'Savings',
        AccountType.investment => 'Investment',
        AccountType.loan => 'Loan',
      };
}

class Account {
  Account({
    required this.id,
    required this.name,
    required this.type,
    required this.currency,
    required this.openingBalance,
    required this.color,
    required this.icon,
    this.archived = false,
    this.sortOrder = 0,
  });

  final String id;
  final String name;
  final AccountType type;
  final String currency;
  final double openingBalance;
  final int color;
  final String icon;
  final bool archived;
  final int sortOrder;

  Account copyWith({
    String? name,
    AccountType? type,
    String? currency,
    double? openingBalance,
    int? color,
    String? icon,
    bool? archived,
    int? sortOrder,
  }) =>
      Account(
        id: id,
        name: name ?? this.name,
        type: type ?? this.type,
        currency: currency ?? this.currency,
        openingBalance: openingBalance ?? this.openingBalance,
        color: color ?? this.color,
        icon: icon ?? this.icon,
        archived: archived ?? this.archived,
        sortOrder: sortOrder ?? this.sortOrder,
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'type': type.name,
        'currency': currency,
        'opening_balance': openingBalance,
        'color': color,
        'icon': icon,
        'archived': archived ? 1 : 0,
        'sort_order': sortOrder,
      };

  factory Account.fromMap(Map<String, Object?> m) => Account(
        id: m['id']! as String,
        name: m['name']! as String,
        type: AccountType.values.firstWhere((e) => e.name == m['type']),
        currency: m['currency']! as String,
        openingBalance: (m['opening_balance']! as num).toDouble(),
        color: (m['color']! as num).toInt(),
        icon: m['icon']! as String,
        archived: (m['archived'] as int? ?? 0) == 1,
        sortOrder: (m['sort_order'] as int? ?? 0),
      );
}
