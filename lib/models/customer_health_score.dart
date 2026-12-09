class CustomerHealthScore {
  final double totalBusinessVolume;
  final double totalOutstanding;
  final int transactionCount;
  final int averagePaymentDelayDays;
  final DateTime? lastTransactionDate;
  final int relationshipAgeDays;
  final double paymentCompletionRatio;

  final int healthScore; // 0 - 100
  final String healthStatus; // Premium Partner, Trusted Partner, Standard Account, Attention Needed, Action Required
  final String statusReason;
  final int paymentDisciplinePoints; // out of 40
  final int revenuePoints; // out of 30
  final int frequencyPoints; // out of 20
  final int relationshipPoints; // out of 10
  final List<String> topRiskFactors;

  CustomerHealthScore({
    required this.totalBusinessVolume,
    required this.totalOutstanding,
    required this.transactionCount,
    required this.averagePaymentDelayDays,
    this.lastTransactionDate,
    required this.relationshipAgeDays,
    required this.paymentCompletionRatio,
    required this.healthScore,
    required this.healthStatus,
    required this.statusReason,
    required this.paymentDisciplinePoints,
    required this.revenuePoints,
    required this.frequencyPoints,
    required this.relationshipPoints,
    required this.topRiskFactors,
  });
}
