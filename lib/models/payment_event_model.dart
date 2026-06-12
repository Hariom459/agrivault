/// Represents a single immutable payment event in the ledger.
class PaymentEvent {
  final int? id;
  final int transactionId;
  final double amount;
  final String paymentMethod;
  final String? paymentReference;
  final String? paymentNote;
  final DateTime paymentDate;
  final DateTime createdAt;

  PaymentEvent({
    this.id,
    required this.transactionId,
    required this.amount,
    required this.paymentMethod,
    this.paymentReference,
    this.paymentNote,
    required this.paymentDate,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'transactionId': transactionId,
      'amount': amount,
      'paymentMethod': paymentMethod,
      'paymentReference': paymentReference,
      'paymentNote': paymentNote,
      'paymentDate': paymentDate.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory PaymentEvent.fromMap(Map<String, dynamic> map) {
    return PaymentEvent(
      id: map['id'] as int?,
      transactionId: map['transactionId'] as int,
      amount: (map['amount'] as num).toDouble(),
      paymentMethod: map['paymentMethod'] as String,
      paymentReference: map['paymentReference'] as String?,
      paymentNote: map['paymentNote'] as String?,
      paymentDate: DateTime.parse(map['paymentDate'] as String),
      createdAt: DateTime.parse(map['createdAt'] as String),
    );
  }

  /// Copies this payment event with potentially new values.
  PaymentEvent copyWith({
    int? id,
    int? transactionId,
    double? amount,
    String? paymentMethod,
    String? paymentReference,
    String? paymentNote,
    DateTime? paymentDate,
    DateTime? createdAt,
  }) {
    return PaymentEvent(
      id: id ?? this.id,
      transactionId: transactionId ?? this.transactionId,
      amount: amount ?? this.amount,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      paymentReference: paymentReference ?? this.paymentReference,
      paymentNote: paymentNote ?? this.paymentNote,
      paymentDate: paymentDate ?? this.paymentDate,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
