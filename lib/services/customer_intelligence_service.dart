import 'package:agrivault/models/customer_health_score.dart';
import 'package:agrivault/models/transaction_model.dart';
import 'package:agrivault/services/database_helper.dart';

class CustomerIntelligenceService {
  final DatabaseHelper _dbHelper = DatabaseHelper();

  Future<CustomerHealthScore> generateIntelligence(int partyId) async {
    final transactions = await _dbHelper.getTransactionsForParty(partyId);

    double totalBusinessVolume = 0;
    double totalOutstanding = 0;
    int transactionCount = transactions.length;
    
    DateTime? lastTransactionDate;
    DateTime? firstTransactionDate;

    int totalPaymentDelayDays = 0;
    int transactionsWithDelayCount = 0;

    for (var t in transactions) {
      totalBusinessVolume += t.totalAmount;
      if (t.outstandingAmount != null) {
        totalOutstanding += t.outstandingAmount!;
      } else if (t.paymentStatus == PaymentStatus.pending) {
        totalOutstanding += t.totalAmount;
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
        ? DateTime.now().difference(firstTransactionDate).inDays
        : 0;

    final double paymentCompletionRatio = totalBusinessVolume > 0
        ? ((totalBusinessVolume - totalOutstanding) / totalBusinessVolume) * 100
        : 100.0;

    // Health Score Calculation
    // 40% Payment Discipline
    double scorePaymentDiscipline = (paymentCompletionRatio / 100.0) * 40;
    
    // 30% Revenue Contribution (up to 1,000,000 INR for 30 pts)
    double scoreRevenue = (totalBusinessVolume / 1000000.0) * 30;
    if (scoreRevenue > 30) scoreRevenue = 30;

    // 20% Transaction Frequency (up to 20 transactions for 20 pts)
    double scoreFrequency = (transactionCount / 20.0) * 20;
    if (scoreFrequency > 20) scoreFrequency = 20;

    // 10% Relationship Age (up to 365 days for 10 pts)
    double scoreAge = (relationshipAgeDays / 365.0) * 10;
    if (scoreAge > 10) scoreAge = 10;

    int healthScore = (scorePaymentDiscipline + scoreRevenue + scoreFrequency + scoreAge).round();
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

    List<String> topRiskFactors = [];
    if (totalOutstanding > (totalBusinessVolume / 12) * 0.6 && totalBusinessVolume > 0) {
      topRiskFactors.add("Outstanding balance exceeds 60% of average monthly volume");
    }
    if (averagePaymentDelayDays > 30) {
      topRiskFactors.add("Average payment delay above 30 days");
    }
    if (lastTransactionDate != null && DateTime.now().difference(lastTransactionDate).inDays > 90) {
      topRiskFactors.add("No transaction in last 90 days");
    }
    if (paymentCompletionRatio < 50) {
      topRiskFactors.add("Payment completion is below 50%");
    }
    
    // Ensure we only return top 3
    if (topRiskFactors.length > 3) {
      topRiskFactors = topRiskFactors.sublist(0, 3);
    }
    if (topRiskFactors.isEmpty) {
      topRiskFactors.add("No significant risk factors");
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
      topRiskFactors: topRiskFactors,
    );
  }
}
