import 'package:agrivault/providers/locale_provider.dart';
import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

class AppStrings {
  final bool isHindi;

  const AppStrings({required this.isHindi});

  static AppStrings of(BuildContext context) {
    final isHindi = context.watch<LocaleProvider>().isHindi;
    return AppStrings(isHindi: isHindi);
  }

  String get navHome => isHindi ? 'होम' : 'Home';
  String get navHistory => isHindi ? 'इतिहास' : 'History';
  String get navPeople => isHindi ? 'खाता बही' : 'People';
  String get navInsights => isHindi ? 'बाज़ार' : 'Insights';

  String get thisMonth => isHindi ? 'इस महीने' : 'This Month';
  String get totalRevenue => isHindi ? 'कुल कारोबार' : 'Total Revenue';
  String get sinceDayOne => isHindi ? 'शुरुआत से' : 'Since day one';
  String get startNewEntry => isHindi ? 'नई एंट्री शुरू करें' : 'START NEW ENTRY';
  String get grainTradeTitle => isHindi ? 'अनाज व्यापार' : 'Grain Trade';
  String get grainTradeSub => isHindi ? 'खरीद या बिक्री' : 'Buy or sell stock';
  String get cleaningWorkTitle => isHindi ? 'सफाई कार्य' : 'Cleaning Work';
  String get cleaningWorkSub => isHindi ? 'सफाई, पैकिंग, दवाई' : 'Clean, pack, medicine';
  String get recentActivity => isHindi ? 'हाल की गतिविधियाँ' : 'Recent activity';
  String get seeAll => isHindi ? 'सभी देखें' : 'See all';
  String get historyTitle => isHindi ? 'लेन-देन इतिहास' : 'History';
  String get peopleLedgerTitle => isHindi ? 'ग्राहक / किसान बही' : 'People Ledger';
  String get marketInsightsTitle => isHindi ? 'बाज़ार और मौसम' : 'Market Insights';
  String get hindiLanguageLabel => isHindi ? 'हिन्दी भाषा' : 'Hindi Language (हिन्दी)';
  String get darkModeLabel => isHindi ? 'डार्क मोड' : 'Dark Mode';
}
