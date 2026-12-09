// ── Payment Status Enum ───────────────────────────────────────────
enum PaymentStatus {
  paid,
  pending,
  partiallyPaid,
}

extension PaymentStatusLabel on PaymentStatus {
  String get label {
    switch (this) {
      case PaymentStatus.paid:
        return 'Paid';
      case PaymentStatus.pending:
        return 'Pending';
      case PaymentStatus.partiallyPaid:
        return 'Partial';
    }
  }

  String get storageValue {
    switch (this) {
      case PaymentStatus.paid:
        return 'paid';
      case PaymentStatus.pending:
        return 'pending';
      case PaymentStatus.partiallyPaid:
        return 'partially_paid';
    }
  }
}

/// Returns null for historical records where paymentStatus IS NULL in the DB.
/// This preserves financial accuracy — we never assume historical payment state.
PaymentStatus? paymentStatusFromStorage(String? value) {
  switch (value) {
    case 'paid':
      return PaymentStatus.paid;
    case 'pending':
      return PaymentStatus.pending;
    case 'partially_paid':
      return PaymentStatus.partiallyPaid;
    default:
      return null; // NULL in DB = legacy record, status unknown
  }
}

// ── Transaction Mode Enum ─────────────────────────────────────────
enum TransactionMode {
  general,
  grainTrade,
  cleaningPackaging,
}

extension TransactionModeLabel on TransactionMode {
  String get label {
    switch (this) {
      case TransactionMode.grainTrade:
        return 'Grain Purchase/Sale';
      case TransactionMode.cleaningPackaging:
        return 'Cleaning & Packaging';
      case TransactionMode.general:
        return 'General Entry';
    }
  }

  String get storageValue {
    switch (this) {
      case TransactionMode.grainTrade:
        return 'grain_trade';
      case TransactionMode.cleaningPackaging:
        return 'cleaning_packaging';
      case TransactionMode.general:
        return 'general';
    }
  }
}

TransactionMode transactionModeFromStorage(String? value) {
  switch (value) {
    case 'grain_trade':
      return TransactionMode.grainTrade;
    case 'cleaning_packaging':
      return TransactionMode.cleaningPackaging;
    default:
      return TransactionMode.general;
  }
}

// ── Trade Direction Enum (for Grain Trade) ────────────────────────
enum TradeDirection {
  sale,
  purchase,
}

extension TradeDirectionLabel on TradeDirection {
  String get label {
    switch (this) {
      case TradeDirection.sale:
        return 'Sale';
      case TradeDirection.purchase:
        return 'Purchase';
    }
  }

  String get storageValue {
    switch (this) {
      case TradeDirection.sale:
        return 'sale';
      case TradeDirection.purchase:
        return 'purchase';
    }
  }
}

TradeDirection? tradeDirectionFromStorage(String? value) {
  switch (value) {
    case 'sale':
      return TradeDirection.sale;
    case 'purchase':
      return TradeDirection.purchase;
    default:
      return null;
  }
}

// ── Transaction Model ─────────────────────────────────────────────
class Transaction {
  final int? id;
  final int? partyId;
  final TransactionMode mode;
  final TradeDirection? tradeDirection;

  // Core fields
  final String customerName;
  final String grainType;
  final double quantity;
  final String paymentMethod;
  final double totalAmount;
  final DateTime date;

  // Extra charges (retained for backward compat — used by Cleaning Work)
  final double? labourQty;
  final double? labourAmt;
  final int? ppBags;
  final int? ppAmt;
  final int? medBalls;
  final int? medAmt;
  final double? chargesPerQuintal;

  // User snapshot fields
  final String? userName;
  final String? companyName;
  final String? userProfileImagePath;

  // ── Payment tracking (nullable — NULL for legacy/historical records) ──
  /// Payment status. NULL means this is a legacy record created before
  /// the payment tracking upgrade. Do NOT assume paid or pending.
  final PaymentStatus? paymentStatus;

  /// Amount actually received. NULL for legacy records.
  /// For partiallyPaid: 0 < amountPaid < totalAmount.
  final double? amountPaid;

  /// Outstanding balance = totalAmount - amountPaid.
  /// Stored explicitly for direct query performance (no recalculation needed).
  /// NULL for legacy records.
  final double? outstandingAmount;

  /// Baseline paid amount for legacy transactions before the ledger existed.
  /// Used mathematically to prevent historical payment loss.
  final double? legacyPaidBaseline;

  /// Date when payment was received (for paid/partially_paid).
  final DateTime? paymentReceivedDate;

  /// Free-text notes — no categories, no dropdowns. Maximum flexibility.
  /// Deprecated in V8: legacy field. Do not use for new transactions.
  final String? paymentNotes;

  /// Dedicated note for the transaction itself (e.g. 'Vishal son of Govind').
  final String? transactionNote;

  /// Transient UI field indicating what matched the search query.
  final String? matchedType;

  /// Transient UI field indicating the exact matched text.
  final String? matchedValue;

  // ── Audit trail (nullable — backfilled from 'date' for pre-upgrade records) ──
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? paymentReceivedAt;

  /// True when this record is a Grain Trade Purchase (inventory bought / money out).
  bool get isPurchase =>
      mode == TransactionMode.grainTrade &&
      tradeDirection == TradeDirection.purchase;

  /// True when this record represents revenue / cash inflow (Grain Sale, Cleaning Work, or legacy general entry).
  bool get isSaleOrService => !isPurchase;

  Transaction({
    this.id,
    this.partyId,
    this.mode = TransactionMode.general,
    this.tradeDirection,
    required this.customerName,
    required this.grainType,
    required num quantity,
    required this.paymentMethod,
    required this.totalAmount,
    required this.date,
    num? labourQty,
    num? labourAmt,
    this.ppBags,
    this.ppAmt,
    this.medBalls,
    this.medAmt,
    num? chargesPerQuintal,
    this.userName,
    this.companyName,
    this.userProfileImagePath,
    // Payment tracking — all nullable for backward compat
    this.paymentStatus,
    this.amountPaid,
    this.outstandingAmount,
    this.legacyPaidBaseline,
    this.paymentReceivedDate,
    this.paymentNotes,
    this.transactionNote,
    // Audit trail — all nullable
    this.createdAt,
    this.updatedAt,
    this.paymentReceivedAt,
    this.matchedType,
    this.matchedValue,
  }) : quantity = quantity.toDouble(),
       chargesPerQuintal = chargesPerQuintal?.toDouble(),
       labourQty = labourQty?.toDouble(),
       labourAmt = labourAmt?.toDouble();

  /// Creates a copy of this transaction with updated fields.
  Transaction copyWith({
    int? id,
    int? partyId,
    TransactionMode? mode,
    TradeDirection? tradeDirection,
    String? customerName,
    String? grainType,
    double? quantity,
    String? paymentMethod,
    double? totalAmount,
    DateTime? date,
    double? labourQty,
    double? labourAmt,
    int? ppBags,
    int? ppAmt,
    int? medBalls,
    int? medAmt,
    double? chargesPerQuintal,
    String? userName,
    String? companyName,
    String? userProfileImagePath,
    PaymentStatus? paymentStatus,
    double? amountPaid,
    double? outstandingAmount,
    double? legacyPaidBaseline,
    DateTime? paymentReceivedDate,
    String? paymentNotes,
    String? transactionNote,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? paymentReceivedAt,
  }) {
    return Transaction(
      id: id ?? this.id,
      partyId: partyId ?? this.partyId,
      mode: mode ?? this.mode,
      tradeDirection: tradeDirection ?? this.tradeDirection,
      customerName: customerName ?? this.customerName,
      grainType: grainType ?? this.grainType,
      quantity: quantity ?? this.quantity,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      totalAmount: totalAmount ?? this.totalAmount,
      date: date ?? this.date,
      labourQty: labourQty ?? this.labourQty,
      labourAmt: labourAmt ?? this.labourAmt,
      ppBags: ppBags ?? this.ppBags,
      ppAmt: ppAmt ?? this.ppAmt,
      medBalls: medBalls ?? this.medBalls,
      medAmt: medAmt ?? this.medAmt,
      chargesPerQuintal: chargesPerQuintal ?? this.chargesPerQuintal,
      userName: userName ?? this.userName,
      companyName: companyName ?? this.companyName,
      userProfileImagePath: userProfileImagePath ?? this.userProfileImagePath,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      amountPaid: amountPaid ?? this.amountPaid,
      outstandingAmount: outstandingAmount ?? this.outstandingAmount,
      legacyPaidBaseline: legacyPaidBaseline ?? this.legacyPaidBaseline,
      paymentReceivedDate: paymentReceivedDate ?? this.paymentReceivedDate,
      paymentNotes: paymentNotes ?? this.paymentNotes,
      transactionNote: transactionNote ?? this.transactionNote,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      paymentReceivedAt: paymentReceivedAt ?? this.paymentReceivedAt,
    );
  }

  /// Serializes to JSON for backup. Separate from SQLite column mapping.
  Map<String, dynamic> toJsonMap() => {
        'id': id,
        'partyId': partyId,
        'operationType': mode.storageValue,
        'tradeDirection': tradeDirection?.storageValue,
        'customerName': customerName,
        'grainType': grainType,
        'quantity': quantity,
        'paymentMethod': paymentMethod,
        'totalAmount': totalAmount,
        'date': date.toIso8601String(),
        'paymentStatus': paymentStatus?.storageValue,
        'amountPaid': amountPaid,
        'outstandingAmount': outstandingAmount,
        'legacyPaidBaseline': legacyPaidBaseline,
        'paymentReceivedDate': paymentReceivedDate?.toIso8601String(),
        'paymentNotes': paymentNotes,
        'transactionNote': transactionNote,
        'labourQty': labourQty,
        'labourAmt': labourAmt,
        'ppBags': ppBags,
        'ppAmt': ppAmt,
        'medBalls': medBalls,
        'medAmt': medAmt,
        'chargesPerQuintal': chargesPerQuintal,
        'userName': userName,
        'companyName': companyName,
        'userProfileImagePath': userProfileImagePath,
        'createdAt': createdAt?.toIso8601String(),
        'updatedAt': updatedAt?.toIso8601String(),
        'paymentReceivedAt': paymentReceivedAt?.toIso8601String(),
      };

  /// Deserializes from cloud backup JSON.
  factory Transaction.fromJsonMap(Map<String, dynamic> json) {
    return Transaction(
      id: json['id'] as int?,
      partyId: json['partyId'] as int?,
      mode: transactionModeFromStorage(json['operationType'] as String?),
      tradeDirection: tradeDirectionFromStorage(json['tradeDirection'] as String?),
      customerName: json['customerName'] as String,
      grainType: json['grainType'] as String,
      quantity: (json['quantity'] as num).toDouble(),
      paymentMethod: json['paymentMethod'] as String,
      totalAmount: (json['totalAmount'] as num).toDouble(),
      date: DateTime.parse(json['date'] as String),
      paymentStatus: paymentStatusFromStorage(json['paymentStatus'] as String?),
      amountPaid: json['amountPaid'] != null ? (json['amountPaid'] as num).toDouble() : null,
      outstandingAmount: json['outstandingAmount'] != null ? (json['outstandingAmount'] as num).toDouble() : null,
      legacyPaidBaseline: json['legacyPaidBaseline'] != null ? (json['legacyPaidBaseline'] as num).toDouble() : null,
      paymentReceivedDate: json['paymentReceivedDate'] != null ? DateTime.parse(json['paymentReceivedDate'] as String) : null,
      paymentNotes: json['paymentNotes'] as String?,
      transactionNote: json['transactionNote'] as String?,
      labourQty: json['labourQty'] != null ? (json['labourQty'] as num).toDouble() : null,
      labourAmt: json['labourAmt'] != null ? (json['labourAmt'] as num).toDouble() : null,
      ppBags: json['ppBags'] as int?,
      ppAmt: json['ppAmt'] as int?,
      medBalls: json['medBalls'] as int?,
      medAmt: json['medAmt'] as int?,
      chargesPerQuintal: json['chargesPerQuintal'] != null ? (json['chargesPerQuintal'] as num).toDouble() : null,
      userName: json['userName'] as String?,
      companyName: json['companyName'] as String?,
      userProfileImagePath: json['userProfileImagePath'] as String?,
      createdAt: json['createdAt'] != null ? DateTime.parse(json['createdAt'] as String) : null,
      updatedAt: json['updatedAt'] != null ? DateTime.parse(json['updatedAt'] as String) : null,
      paymentReceivedAt: json['paymentReceivedAt'] != null ? DateTime.parse(json['paymentReceivedAt'] as String) : null,
    );
  }
}
