enum VisitOutcome {
  orderTaken('Order taken'),
  followUp('Follow-up needed'),
  noOrder('No order'),
  shopClosed('Shop closed');

  const VisitOutcome(this.label);
  final String label;
}

class Visit {
  const Visit({
    required this.id,
    required this.shopName,
    required this.outcome,
    required this.note,
    required this.createdAt,
    this.syncedAt,
    this.attempts = 0,
    this.nextAttemptAt,
    this.lastError,
  });

  final String id;
  final String shopName;
  final VisitOutcome outcome;
  final String note;
  final DateTime createdAt;
  final DateTime? syncedAt;
  final int attempts;
  final DateTime? nextAttemptAt;
  final String? lastError;
  bool get isSynced => syncedAt != null;

  Map<String, Object?> toMap() => {
    'id': id,
    'shop_name': shopName,
    'outcome': outcome.name,
    'note': note,
    'created_at': createdAt.millisecondsSinceEpoch,
    'synced_at': syncedAt?.millisecondsSinceEpoch,
    'attempts': attempts,
    'next_attempt_at': nextAttemptAt?.millisecondsSinceEpoch,
    'last_error': lastError,
  };

  factory Visit.fromMap(Map<String, Object?> row) => Visit(
    id: row['id'] as String,
    shopName: row['shop_name'] as String,
    outcome: VisitOutcome.values.byName(row['outcome'] as String),
    note: row['note'] as String,
    createdAt: DateTime.fromMillisecondsSinceEpoch(row['created_at'] as int),
    syncedAt: _date(row['synced_at']),
    attempts: row['attempts'] as int,
    nextAttemptAt: _date(row['next_attempt_at']),
    lastError: row['last_error'] as String?,
  );

  static DateTime? _date(Object? value) =>
      value == null ? null : DateTime.fromMillisecondsSinceEpoch(value as int);
}
