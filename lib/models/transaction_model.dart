class Transaction {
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
