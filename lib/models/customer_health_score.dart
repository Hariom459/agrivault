class CustomerHealthScore {
  final double totalBusinessVolume;
  final double totalOutstanding;
  final int transactionCount;
  final int averagePaymentDelayDays;
  final DateTime? lastTransactionDate;
  final int relationshipAgeDays;
  final double paymentCompletionRatio;

  final int healthScore; // 0 - 100
  final String healthStatus; // VIP, Reliable, Average, Risky, High Risk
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
    required this.topRiskFactors,
  });
}
