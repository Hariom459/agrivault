import 'package:agrivault/models/customer_health_score.dart';
import 'package:agrivault/models/transaction_model.dart';
import 'package:agrivault/services/database_helper.dart';

class CustomerIntelligenceService {
  final DatabaseHelper _dbHelper = DatabaseHelper();

  Future<CustomerHealthScore> generateIntelligence(int partyId) async {
    final transactions = await _dbHelper.getTransactionsForParty(partyId);
    return computeHealthScore(transactions);
  }

  CustomerHealthScore computeHealthScore(
    List<Transaction> transactions, {
    DateTime? now,
  }) {
    final referenceNow = now ?? DateTime.now();

    double totalBusinessVolume = 0;
    double totalOutstanding = 0;
    double receivableOutstanding = 0;
    double payableOutstanding = 0;
    int transactionCount = transactions.length;
    
    DateTime? lastTransactionDate;
    DateTime? firstTransactionDate;

    int totalPaymentDelayDays = 0;
    int transactionsWithDelayCount = 0;

    for (var t in transactions) {
      totalBusinessVolume += t.totalAmount;
      final double txDue;
      if (t.outstandingAmount != null) {
        txDue = t.outstandingAmount!;
      } else if (t.paymentStatus == PaymentStatus.pending) {
        txDue = t.totalAmount;
      } else {
        txDue = 0;
      }
      totalOutstanding += txDue;
      if (t.isPurchase) {
        payableOutstanding += txDue;
      } else {
        receivableOutstanding += txDue;
      }

      if (lastTransactionDate == null || t.date.isAfter(lastTransactionDate)) {
        lastTransactionDate = t.date;
      }

      if (firstTransactionDate == null || t.date.isBefore(firstTransactionDate)) {
        firstTransactionDate = t.date;
      }

      // Calculate delay if payment is fully or partially paid and has a date
      if ((t.paymentStatus == PaymentStatus.paid || t.paymentStatus == PaymentStatus.partiallyPaid) &&
          t.paymentReceivedDate != null) {
        final delay = t.paymentReceivedDate!.difference(t.date).inDays;
        if (delay >= 0) {
          totalPaymentDelayDays += delay;
          transactionsWithDelayCount++;
        }
      }
    }

    final int averagePaymentDelayDays = transactionsWithDelayCount > 0
        ? (totalPaymentDelayDays / transactionsWithDelayCount).round()
        : 0;

    final int relationshipAgeDays = firstTransactionDate != null
        ? referenceNow.difference(firstTransactionDate).inDays
        : 0;

    final double paymentCompletionRatio = totalBusinessVolume > 0
        ? ((totalBusinessVolume - totalOutstanding) / totalBusinessVolume) * 100
        : 100.0;

    // Health Score Calculation
    // 40% Payment Discipline
    double scorePaymentDiscipline = (paymentCompletionRatio / 100.0) * 40;
    if (scorePaymentDiscipline > 40) scorePaymentDiscipline = 40;
    if (scorePaymentDiscipline < 0) scorePaymentDiscipline = 0;

    // 30% Revenue Contribution (up to 1,000,000 INR for 30 pts)
    double scoreRevenue = (totalBusinessVolume / 1000000.0) * 30;
    if (scoreRevenue > 30) scoreRevenue = 30;

    // 20% Transaction Frequency (up to 20 transactions for 20 pts)
    double scoreFrequency = (transactionCount / 20.0) * 20;
    if (scoreFrequency > 20) scoreFrequency = 20;

    // 10% Relationship Age (up to 365 days for 10 pts)
    double scoreAge = (relationshipAgeDays / 365.0) * 10;
    if (scoreAge > 10) scoreAge = 10;

    final int paymentDisciplinePoints = scorePaymentDiscipline.round();
    final int revenuePoints = scoreRevenue.round();
    final int frequencyPoints = scoreFrequency.round();
    final int relationshipPoints = scoreAge.round();

    int healthScore =
        (scorePaymentDiscipline + scoreRevenue + scoreFrequency + scoreAge)
            .round();
    if (healthScore > 100) healthScore = 100;
    if (healthScore < 0) healthScore = 0;

    String healthStatus;
    if (healthScore >= 90) {
      healthStatus = "Premium Partner";
    } else if (healthScore >= 75) {
      healthStatus = "Trusted Partner";
    } else if (healthScore >= 50) {
      healthStatus = "Standard Account";
    } else if (healthScore >= 30) {
      healthStatus = "Attention Needed";
    } else {
      healthStatus = "Action Required";
    }

    final int? daysSinceLastTx = lastTransactionDate != null
        ? referenceNow.difference(lastTransactionDate).inDays
        : null;

    final String statusReason = _buildStatusReason(
      healthScore: healthScore,
      transactionCount: transactionCount,
      totalBusinessVolume: totalBusinessVolume,
      totalOutstanding: totalOutstanding,
      paymentCompletionRatio: paymentCompletionRatio,
      averagePaymentDelayDays: averagePaymentDelayDays,
      relationshipAgeDays: relationshipAgeDays,
      daysSinceLastTx: daysSinceLastTx,
      revenuePoints: revenuePoints,
      frequencyPoints: frequencyPoints,
      relationshipPoints: relationshipPoints,
    );

    List<String> topRiskFactors = [];
    if (totalOutstanding > (totalBusinessVolume / 12) * 0.6 && totalBusinessVolume > 0) {
      topRiskFactors.add("Outstanding balance exceeds 60% of average monthly volume");
    } else if (totalOutstanding > 0) {
      if (payableOutstanding > 0 && receivableOutstanding == 0) {
        topRiskFactors.add(
            "₹${totalOutstanding.toStringAsFixed(0)} payable balance awaiting supplier settlement");
      } else {
        topRiskFactors.add(
            "₹${totalOutstanding.toStringAsFixed(0)} outstanding balance awaiting collection");
      }
    }
    if (averagePaymentDelayDays > 30) {
      topRiskFactors.add("Average payment delay above 30 days");
    }
    if (daysSinceLastTx != null && daysSinceLastTx > 90) {
      topRiskFactors.add("No transaction in last 90 days ($daysSinceLastTx days ago)");
    }
    if (paymentCompletionRatio < 50) {
      topRiskFactors.add("Payment completion is below 50%");
    }

    // Ensure we only return top 3
    if (topRiskFactors.length > 3) {
      topRiskFactors = topRiskFactors.sublist(0, 3);
    }
    if (topRiskFactors.isEmpty) {
      if (healthScore < 50) {
        topRiskFactors.add(
            "No overdue payment risks; score is low due to limited history ($transactionCount ${transactionCount == 1 ? 'entry' : 'entries'})");
      } else {
        topRiskFactors.add("No significant risk factors");
      }
    }

    return CustomerHealthScore(
      totalBusinessVolume: totalBusinessVolume,
      totalOutstanding: totalOutstanding,
      transactionCount: transactionCount,
      averagePaymentDelayDays: averagePaymentDelayDays,
      lastTransactionDate: lastTransactionDate,
      relationshipAgeDays: relationshipAgeDays,
      paymentCompletionRatio: paymentCompletionRatio,
      healthScore: healthScore,
      healthStatus: healthStatus,
      statusReason: statusReason,
      paymentDisciplinePoints: paymentDisciplinePoints,
      revenuePoints: revenuePoints,
      frequencyPoints: frequencyPoints,
      relationshipPoints: relationshipPoints,
      topRiskFactors: topRiskFactors,
    );
  }

  String _buildStatusReason({
    required int healthScore,
    required int transactionCount,
    required double totalBusinessVolume,
    required double totalOutstanding,
    required double paymentCompletionRatio,
    required int averagePaymentDelayDays,
    required int relationshipAgeDays,
    required int? daysSinceLastTx,
    required int revenuePoints,
    required int frequencyPoints,
    required int relationshipPoints,
  }) {
    if (transactionCount == 0) {
      return "No transactions recorded yet for this account.";
    }

    final List<String> concerns = [];
    if (totalOutstanding > 0 && paymentCompletionRatio < 90) {
      concerns.add(
          "₹${totalOutstanding.toStringAsFixed(0)} remains unpaid (${paymentCompletionRatio.toStringAsFixed(0)}% collected)");
    }
    if (averagePaymentDelayDays > 30) {
      concerns.add("payments average $averagePaymentDelayDays days late");
    }
    if (daysSinceLastTx != null && daysSinceLastTx > 90) {
      concerns.add("no activity for $daysSinceLastTx days");
    }

    if (concerns.isNotEmpty) {
      final joined = concerns.join(', ');
      return "Flagged because $joined.";
    }

    if (healthScore >= 75) {
      return "Strong track record with ${paymentCompletionRatio.toStringAsFixed(0)}% payment completion across $transactionCount entries (₹${totalBusinessVolume.toStringAsFixed(0)} total).";
    }

    final List<String> growthFactors = [];
    if (frequencyPoints < 10) {
      growthFactors.add(
          "low order frequency ($transactionCount ${transactionCount == 1 ? 'entry' : 'entries'})");
    }
    if (revenuePoints < 15) {
      growthFactors.add(
          "moderate business volume (₹${totalBusinessVolume.toStringAsFixed(0)})");
    }
    if (relationshipPoints < 5) {
      growthFactors.add("a newer account ($relationshipAgeDays days)");
    }

    if (growthFactors.isNotEmpty) {
      return "Payments are on track (${paymentCompletionRatio.toStringAsFixed(0)}% collected), but the score is held down by ${growthFactors.join(' and ')}.";
    }

    return "Steady account with ${paymentCompletionRatio.toStringAsFixed(0)}% payment completion across $transactionCount entries.";
  }
}
