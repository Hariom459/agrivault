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

class Transaction {
  final int? id;
  final int? partyId;
  final TransactionMode mode;
  final String customerName;
  final String grainType;
  final int quantity;
  final String paymentMethod;
  final double totalAmount;
  final DateTime date;
  final int? labourQty;
  final int? labourAmt;
  final int? ppBags;
  final int? ppAmt;
  final int? medBalls;
  final int? medAmt;
  final String? userName;
  final String? companyName;
  final String? userProfileImagePath;

  // ✨ ADDED: New field for charges per quintal
  final int? chargesPerQuintal;

  Transaction({
    this.id,
    this.partyId,
    this.mode = TransactionMode.general,
    required this.customerName,
    required this.grainType,
    required this.quantity,
    required this.paymentMethod,
    required this.totalAmount,
    required this.date,
    this.labourQty,
    this.labourAmt,
    this.ppBags,
    this.ppAmt,
    this.medBalls,
    this.medAmt,
    this.userName,
    this.companyName,
    this.userProfileImagePath,
    // Add new field to the constructor
    this.chargesPerQuintal,
  });
}
