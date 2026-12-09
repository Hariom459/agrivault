import 'package:agrivault/models/party_model.dart';
import 'package:agrivault/models/transaction_model.dart';
import 'package:agrivault/providers/locale_provider.dart';
import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

class AppStrings {
  final bool isHindi;

  const AppStrings({required this.isHindi});

  static AppStrings of(BuildContext context) {
    try {
      final isHindi = context.watch<LocaleProvider>().isHindi;
      return AppStrings(isHindi: isHindi);
    } on ProviderNotFoundException {
      return const AppStrings(isHindi: false);
    }
  }

  // ── Navigation ────────────────────────────────────────────────────────────
  String get navHome => isHindi ? 'होम' : 'Home';
  String get navHistory => isHindi ? 'इतिहास' : 'History';
  String get navPeople => isHindi ? 'खाता बही' : 'People';
  String get navInsights => isHindi ? 'बाज़ार' : 'Insights';

  // ── Common Actions & Words ────────────────────────────────────────────────
  String get cancel => isHindi ? 'रद्द करें' : 'Cancel';
  String get save => isHindi ? 'सहेजें' : 'Save';
  String get update => isHindi ? 'अपडेट करें' : 'Update';
  String get delete => isHindi ? 'हटाएं' : 'Delete';
  String get ok => isHindi ? 'ठीक है' : 'OK';
  String get refresh => isHindi ? 'रिफ्रेश' : 'Refresh';
  String get total => isHindi ? 'कुल' : 'Total';
  String get entries => isHindi ? 'प्रविष्टियाँ' : 'Entries';
  String get avg => isHindi ? 'औसत' : 'Avg';
  String get all => isHindi ? 'सभी' : 'All';
  String get from => isHindi ? 'से' : 'From';
  String get to => isHindi ? 'तक' : 'To';
  String get reset => isHindi ? 'रीसेट' : 'Reset';
  String get apply => isHindi ? 'लागू करें' : 'Apply';
  String get amountWord => isHindi ? 'राशि' : 'Amount';
  String get quantityWord => isHindi ? 'मात्रा' : 'Quantity';

  // ── Localized Domain Labels (display-only; DB keeps stable English keys) ──
  String modeLabel(TransactionMode mode) {
    switch (mode) {
      case TransactionMode.grainTrade:
        return isHindi ? 'अनाज व्यापार' : 'Grain Purchase/Sale';
      case TransactionMode.cleaningPackaging:
        return isHindi ? 'सफाई व पैकिंग' : 'Cleaning & Packaging';
      case TransactionMode.general:
        return isHindi ? 'सामान्य प्रविष्टि' : 'General Entry';
    }
  }

  String tradeDirectionLabel(TradeDirection direction) {
    switch (direction) {
      case TradeDirection.sale:
        return isHindi ? 'बिक्री' : 'Sale';
      case TradeDirection.purchase:
        return isHindi ? 'खरीद' : 'Purchase';
    }
  }

  String paymentStatusLabel(PaymentStatus status) {
    switch (status) {
      case PaymentStatus.paid:
        return isHindi ? 'भुगतान हो गया' : 'Paid';
      case PaymentStatus.pending:
        return isHindi ? 'बाकी' : 'Pending';
      case PaymentStatus.partiallyPaid:
        return isHindi ? 'आंशिक' : 'Partial';
    }
  }

  String paymentMethodLabel(String method) {
    if (!isHindi) return method;
    switch (method.trim().toLowerCase()) {
      case 'cash':
        return 'नकद (Cash)';
      case 'cheque':
        return 'चेक (Cheque)';
      case 'online':
        return 'ऑनलाइन (Online)';
      case 'credit':
        return 'उधार (Credit)';
      default:
        return method;
    }
  }

  String partyTypeLabel(PartyType type) {
    if (!isHindi) return type.label;
    switch (type) {
      case PartyType.farmer:
        return 'किसान';
      case PartyType.customer:
        return 'ग्राहक';
      case PartyType.dalal:
        return 'दलाल';
      case PartyType.supplier:
        return 'सप्लायर';
    }
  }

  // ── Home & Drawer ─────────────────────────────────────────────────────────
  String helloGreeting(String name) =>
      isHindi ? 'नमस्ते, $name 👋' : 'Hello, $name 👋';

  String get thisMonth => isHindi ? 'इस महीने' : 'This Month';
  String get totalRevenue => isHindi ? 'बिक्री व कार्य' : 'Sales & Work';
  String get purchasesLabel => isHindi ? 'कुल खरीद' : 'Purchases';
  String get netLabel => isHindi ? 'शुद्ध' : 'Net';
  String get sinceDayOne => isHindi ? 'शुरुआत से' : 'Since day one';
  String entriesCount(int n) => isHindi ? '$n प्रविष्टियाँ' : '$n entries';
  String boughtSummary(String amount) =>
      isHindi ? 'खरीद: ₹$amount' : 'Bought: ₹$amount';
  String toReceiveCount(int n) =>
      isHindi ? 'लेने हैं ($n)' : 'To Receive ($n)';
  String toPayCount(int n) => isHindi ? 'देने हैं ($n)' : 'To Pay ($n)';

  String get startNewEntry =>
      isHindi ? 'नई एंट्री शुरू करें' : 'START NEW ENTRY';
  String get grainTradeTitle => isHindi ? 'अनाज व्यापार' : 'Grain Trade';
  String get grainTradeSub => isHindi ? 'खरीद या बिक्री' : 'Buy or sell stock';
  String get cleaningWorkTitle => isHindi ? 'सफाई कार्य' : 'Cleaning Work';
  String get cleaningWorkSub =>
      isHindi ? 'सफाई, पैकिंग, दवाई' : 'Clean, pack, medicine';
  String get recentActivity =>
      isHindi ? 'हाल की गतिविधियाँ' : 'Recent activity';
  String get seeAll => isHindi ? 'सभी देखें' : 'See all';
  String get noTransactionsYet =>
      isHindi ? 'अभी तक कोई लेन-देन नहीं' : 'No transactions yet';
  String get noTransactionsSub => isHindi
      ? 'अपनी पहली एंट्री दर्ज करने के लिए ऊपर चुनें'
      : 'Tap Start New Entry to record your first deal';
  String get deleteTxTitle => isHindi ? 'क्या आप निश्चित हैं?' : 'Are you sure?';
  String get deleteTxMessage => isHindi
      ? 'क्या आप इस लेन-देन को स्थायी रूप से हटाना चाहते हैं?'
      : 'Do you want to permanently delete this transaction?';

  String get syncSavedWaiting => isHindi
      ? 'लोकल में सेव · नेटवर्क की प्रतीक्षा'
      : 'Saved locally · Waiting for network';
  String get syncSavedSoon => isHindi
      ? 'लोकल में सेव · जल्द सिंक होगा'
      : 'Saved locally · Syncing soon';
  String get syncSyncing =>
      isHindi ? 'क्लाउड पर सिंक हो रहा है...' : 'Syncing to cloud...';
  String syncSyncedAt(String time) => isHindi
      ? (time.isNotEmpty ? 'सिंक हो गया · $time' : 'सिंक हो गया')
      : (time.isNotEmpty ? 'Synced · $time' : 'Synced');

  String get drawerGeneral => isHindi ? 'सामान्य' : 'General';
  String get drawerAbout => isHindi ? 'जानकारी' : 'About';
  String get drawerAccount => isHindi ? 'खाता' : 'Account';
  String get peopleLedgerTitle =>
      isHindi ? 'ग्राहक / किसान बही' : 'People Ledger';
  String get businessCharts => isHindi ? 'व्यापार चार्ट' : 'Business Charts';
  String get backupRestore =>
      isHindi ? 'बैकअप और रीस्टोर' : 'Backup & Restore';
  String get exportData => isHindi ? 'डेटा एक्सपोर्ट' : 'Export Data';
  String get marketInsightsTitle =>
      isHindi ? 'बाज़ार और मौसम' : 'Market Insights';
  String get hindiLanguageLabel =>
      isHindi ? 'हिन्दी भाषा' : 'Hindi Language (हिन्दी)';
  String get darkModeLabel => isHindi ? 'डार्क मोड' : 'Dark Mode';
  String get aboutAgrivault =>
      isHindi ? 'एग्रीवॉल्ट के बारे में' : 'About AgriVault';
  String get termsPrivacy =>
      isHindi ? 'नियम और गोपनीयता' : 'Terms & Privacy';
  String get technologyUsed => isHindi ? 'उपयोग की गई तकनीक' : 'Technology Used';
  String get signOut => isHindi ? 'साइन आउट' : 'Sign Out';
  String get signOutTitle => isHindi ? 'साइन आउट करें?' : 'Sign out?';
  String get signOutMessage => isHindi
      ? 'आप लॉगिन स्क्रीन पर वापस चले जाएंगे।'
      : 'You will be returned to the login screen.';

  // ── Transaction Entry Form ────────────────────────────────────────────────
  String formTitle(TransactionMode mode, bool isEditing) {
    final base = modeLabel(mode);
    if (!isEditing) return base;
    return isHindi ? '$base संपादित करें' : 'Edit $base';
  }

  String get tradeTypeLabel => isHindi ? 'व्यापार का प्रकार' : 'Trade Type';
  String get salePillLabel =>
      isHindi ? 'बिक्री (पैसा आएगा)' : 'Sale (Sell · Cash In)';
  String get purchasePillLabel =>
      isHindi ? 'खरीद (पैसा जाएगा)' : 'Purchase (Buy · Cash Out)';
  String get customerBuyerLabel =>
      isHindi ? 'ग्राहक / खरीदार का नाम' : 'Customer / Buyer Name';
  String get supplierFarmerLabel =>
      isHindi ? 'किसान / सप्लायर का नाम' : 'Supplier / Farmer Name';
  String get farmerCustomerLabel =>
      isHindi ? 'किसान / ग्राहक का नाम' : 'Farmer / Customer Name';
  String get enterCustomerHint => isHindi
      ? 'ग्राहक या खरीदार का नाम दर्ज करें'
      : 'Enter customer or buyer name';
  String get enterSupplierHint => isHindi
      ? 'किसान या सप्लायर का नाम दर्ज करें'
      : 'Enter farmer or supplier name';
  String get enterFarmerHint => isHindi
      ? 'किसान या ग्राहक का नाम दर्ज करें'
      : 'Enter farmer or customer name';

  String get grainTypeLabel => isHindi ? 'अनाज का प्रकार' : 'Grain Type';
  String get selectGrainHint => isHindi ? 'अनाज चुनें' : 'Select Grain';
  String get customGrainHint => isHindi
      ? 'अनाज का नाम लिखें (जैसे धान, सरसों)'
      : 'Enter grain name (e.g., Paddy, Mustard)';
  String get quantityLabel => isHindi ? 'मात्रा (क्विंटल)' : 'Quantity';
  String get rawQuantityLabel =>
      isHindi ? 'कच्ची मात्रा (क्विंटल)' : 'Raw Quantity';
  String get paymentReceivedViaLabel =>
      isHindi ? 'भुगतान प्राप्ति (पैसा आया)' : 'Payment (Received Via)';
  String get paymentPaidViaLabel =>
      isHindi ? 'भुगतान माध्यम (पैसा दिया)' : 'Payment (Paid Out Via)';
  String get paymentLabel => isHindi ? 'भुगतान का तरीका' : 'Payment';
  String get selectPaymentHint => isHindi ? 'चुनें' : 'Select Payment';
  String get rateChargesLabel =>
      isHindi ? 'दर / भाव (प्रति क्विंटल)' : 'Rate / Charges (per Quintal)';
  String get cleaningChargesLabel => isHindi
      ? 'सफाई शुल्क (प्रति क्विंटल)'
      : 'Cleaning Charges (per Quintal)';
  String get addNoteBtn => isHindi ? '+ नोट जोड़ें' : '+ Add note';
  String get extraChargesBtn => isHindi ? 'अतिरिक्त खर्च' : 'Extra charges';
  String get serviceExtrasBtn => isHindi ? 'सेवा शुल्क' : 'Service extras';
  String get extraChargesTitle =>
      isHindi ? 'अतिरिक्त शुल्क' : 'Extra Charges';
  String get serviceExtrasTitle => isHindi ? 'अतिरिक्त सेवाएं' : 'Service Extras';
  String get extraLabourLabel =>
      isHindi ? 'अतिरिक्त मजदूरी शुल्क' : 'Extra labour charges';
  String get ppBagsLabel => isHindi ? 'पीपी बोरे (PP Bags)' : 'PP Bags';
  String get medicineBallLabel =>
      isHindi ? 'दवाई गोली (Medicine ball)' : 'Medicine ball';
  String get bagsHint => isHindi ? 'बोरों की संख्या' : 'No. of Bags';
  String get ballsHint => isHindi ? 'गोलियों की संख्या' : 'No. of balls';
  String get paymentNotesLabel => isHindi ? 'लेन-देन नोट' : 'Transaction Notes';
  String get paymentNotesHint => isHindi
      ? 'उदा. दलाल के माध्यम से, समझौते में समायोजित...'
      : 'e.g. Received through broker, Adjusted in settlement...';
  String get totalAmountCaps => isHindi ? 'कुल राशि' : 'TOTAL AMOUNT';
  String get totalReceivableCaps =>
      isHindi ? 'कुल प्राप्य (पैसा आएगा)' : 'TOTAL RECEIVABLE';
  String get totalPayableCaps =>
      isHindi ? 'कुल देय (पैसा जाएगा)' : 'TOTAL PAYABLE';
  String get fillRequiredFieldsMsg => isHindi
      ? 'कृपया सभी आवश्यक जानकारी भरें।'
      : 'Please fill all required fields.';
  String get txSavedMsg => isHindi
      ? 'लेन-देन सफलतापूर्वक सहेजा गया!'
      : 'Transaction Saved Successfully!';
  String get txUpdatedMsg => isHindi
      ? 'लेन-देन सफलतापूर्वक अपडेट हो गया!'
      : 'Transaction Updated Successfully!';

  // ── History & Filters ─────────────────────────────────────────────────────
  String get historyTitle => isHindi ? 'लेन-देन इतिहास' : 'History';
  String get searchRecordsHint => isHindi
      ? 'ग्राहक, किसान, अनाज या संदर्भ खोजें...'
      : 'Search customer records...';
  String get clearFilters => isHindi ? 'फ़िल्टर हटाएं' : 'Clear Filters';
  String get noMatchingRecords => isHindi
      ? 'कोई मिलता-जुलता रिकॉर्ड नहीं मिला'
      : 'No matching records found';
  String get filterTitle =>
      isHindi ? 'लेन-देन फ़िल्टर करें' : 'Filter Transactions';
  String get filterWorkType => isHindi ? 'कार्य का प्रकार' : 'Work Type';
  String get filterTradeDirection =>
      isHindi ? 'अनाज व्यापार दिशा' : 'Grain Trade Direction';
  String get filterGrainType => isHindi ? 'अनाज का प्रकार' : 'Grain Type';
  String get filterPaymentStatus =>
      isHindi ? 'भुगतान स्थिति' : 'Payment Status';
  String get filterDateRange => isHindi ? 'दिनांक सीमा' : 'Date Range';
  String get applyFilters => isHindi ? 'फ़िल्टर लागू करें' : 'Apply Filters';
  String get allGrains => isHindi ? 'सभी अनाज' : 'All Grains';
  String get startDate => isHindi ? 'प्रारंभ तिथि' : 'Start Date';
  String get endDate => isHindi ? 'अंतिम तिथि' : 'End Date';

  // ── People Directory & Party Ledger ───────────────────────────────────────
  String get partiesCountLabel => isHindi ? 'खाते' : 'Parties';
  String get totalVolumeLabel => isHindi ? 'कुल कारोबार' : 'Total Volume';
  String get avgDealLabel => isHindi ? 'औसत सौदा' : 'Avg Deal';
  String get searchPeopleHint => isHindi
      ? 'राम, गोपाल, किसान, सप्लायर खोजें...'
      : 'Search Ram, Gopal, supplier, farmer...';
  String get noPeopleFound =>
      isHindi ? 'कोई व्यक्ति नहीं मिला' : 'No people found';
  String get allSegment => isHindi ? 'सभी' : 'All';
  String get grainTradeShort => isHindi ? 'अनाज व्यापार' : 'Grain Trade';
  String get cleaningShort => isHindi ? 'सफाई कार्य' : 'Cleaning';
  String get salesAndWork => isHindi ? 'बिक्री व कार्य' : 'Sales & Work';
  String get netBalance => isHindi ? 'शुद्ध हिसाब' : 'Net Balance';
  String get receivableDueLabel =>
      isHindi ? 'बाकी लेना (प्राप्य)' : 'To Receive (Receivable)';
  String get payableDueLabel =>
      isHindi ? 'बाकी देना (खरीद उधार)' : 'To Pay (Purchase Due)';
  String get remindBtn => isHindi ? 'याद दिलाएं' : 'Remind';
  String get youOweNotice =>
      isHindi ? 'देय भुगतान' : 'You Owe';
  String get customerIntelligenceTitle =>
      isHindi ? 'ग्राहक विश्लेषण (Intelligence)' : 'Customer Intelligence';
  String get combinedHealthSub => isHindi
      ? 'सभी कार्यों का संयुक्त स्वास्थ्य स्कोर'
      : 'Combined health score across all work';
  String get editContactDetails =>
      isHindi ? 'संपर्क विवरण संपादित करें' : 'Edit Party Details';
  String get phoneNumberLabel => isHindi ? 'फ़ोन नंबर' : 'Phone Number';
  String get addressLabel => isHindi ? 'पता / गाँव / मंडी' : 'Address';
  String get notesLabel => isHindi ? 'नोट्स' : 'Notes';
  String get saveDetailsBtn => isHindi ? 'विवरण सहेजें' : 'Save Details';
  String get noGrainEntries =>
      isHindi ? 'अभी तक कोई अनाज व्यापार प्रविष्टि नहीं।' : 'No grain trading entries yet.';
  String get noCleaningEntries =>
      isHindi ? 'अभी तक कोई सफाई कार्य प्रविष्टि नहीं।' : 'No cleaning work entries yet.';
  String get noTransactionsFound =>
      isHindi ? 'कोई लेन-देन नहीं मिला।' : 'No transactions found.';

  // ── Transaction Details, Payment Update & Outstanding Sheet ───────────────
  String get txDetailsTitle =>
      isHindi ? 'लेन-देन विवरण' : 'Transaction Details';
  String get entryTypeRow => isHindi ? 'प्रविष्टि प्रकार:' : 'Entry Type:';
  String get customerNameRow => isHindi ? 'ग्राहक का नाम:' : 'Customer Name:';
  String get supplierNameRow => isHindi ? 'सप्लायर / किसान:' : 'Supplier Name:';
  String get grainTypeRow => isHindi ? 'अनाज प्रकार:' : 'Grain Type:';
  String get quantityQuintalsRow =>
      isHindi ? 'मात्रा (क्विंटल):' : 'Quantity (Quintals):';
  String get chargesPerQuintalRow =>
      isHindi ? 'दर (प्रति क्विंटल):' : 'Charges (per Quintal):';
  String get paymentMethodRow =>
      isHindi ? 'भुगतान माध्यम:' : 'Payment Method:';
  String get totalAmountTitle => isHindi ? 'कुल राशि' : 'Total Amount';
  String get totalPayableTitle => isHindi ? 'कुल देय राशि' : 'Total Payable';
  String get paidLabel => isHindi ? 'प्राप्त' : 'Paid';
  String get paidOutLabel => isHindi ? 'भुगतान किया' : 'Paid Out';
  String get balanceDueLabel => isHindi ? 'बाकी लेना' : 'Balance Due';
  String get payableDueShortLabel => isHindi ? 'बाकी देना' : 'Payable Due';
  String get txNotesSection => isHindi ? 'लेन-देन नोट्स' : 'Transaction Notes';
  String get paymentHistorySection =>
      isHindi ? 'भुगतान इतिहास' : 'Payment History';
  String get auditTrailSection => isHindi ? 'ऑडिट विवरण' : 'Audit Trail';
  String get markAsPaidBtn =>
      isHindi ? 'भुगतान दर्ज करें' : 'Mark as Paid';
  String get officialReceiptBadge =>
      isHindi ? 'आधिकारिक रसीद' : 'OFFICIAL RECEIPT';
  String get purchaseVoucherBadge =>
      isHindi ? 'खरीद वाउचर' : 'PURCHASE VOUCHER';

  String get outstandingPaymentsTitle =>
      isHindi ? 'बाकी भुगतान (लेन-देन)' : 'Outstanding Payments';
  String get allCaughtUp => isHindi ? 'सब हिसाब बराबर है!' : 'All caught up!';
  String get noOutstandingAtThisTime => isHindi
      ? 'इस समय कोई बाकी भुगतान नहीं है।'
      : 'No outstanding payments at this time.';
  String txNeedAttentionCount(int n) => isHindi
      ? '$n लेन-देन में भुगतान शेष है'
      : '$n transaction${n == 1 ? '' : 's'} need attention';
  String get receivableTag => isHindi ? 'लेना है' : 'Receivable';
  String get payableTag => isHindi ? 'देना है' : 'Payable';

  String get updatePaymentTitle =>
      isHindi ? 'भुगतान अपडेट करें' : 'Update Payment';
  String get fullPaymentBtn => isHindi ? 'पूरा भुगतान' : 'Full Payment';
  String get partialPaymentBtn => isHindi ? 'आंशिक भुगतान' : 'Partial';
  String get amountReceivedThisPayment => isHindi
      ? 'इस बार प्राप्त राशि (₹)'
      : 'Amount Received This Payment (₹)';
  String get amountPaidOutThisPayment => isHindi
      ? 'इस बार भुगतान की गई राशि (₹)'
      : 'Amount Paid Out This Payment (₹)';
  String get savePaymentBtn => isHindi ? 'भुगतान सहेजें' : 'Save Payment';

  // ── Analytics Page ────────────────────────────────────────────────────────
  String get businessViewTitle => isHindi ? 'व्यापार विश्लेषण' : 'Business View';
  String get grainSalesTile => isHindi ? 'अनाज बिक्री' : 'Grain Sales';
  String get grainPurchasesTile => isHindi ? 'अनाज खरीद' : 'Grain Purchases';
  String get cleaningWorkTile => isHindi ? 'सफाई कार्य' : 'Cleaning Work';
  String get netTradeBalanceTile =>
      isHindi ? 'शुद्ध व्यापार संतुलन' : 'Net Trade Balance';
  String get monthlyCashFlowTitle =>
      isHindi ? 'मासिक बिक्री व सेवा आय' : 'Monthly Sales & Work';
  String get inThousands => isHindi ? '₹1,000 में' : 'in ₹1,000';
  String get nextMonthEstimateTitle =>
      isHindi ? 'अगले महीने का अनुमान' : 'Next Month Estimate';
  String get forecastDisclaimer => isHindi
      ? 'हाल के मासिक बिक्री व कार्य औसत पर आधारित व्यापारिक अनुमान।'
      : 'Based on recent monthly sales & work averages.';
  String get topGrainsTitle =>
      isHindi ? 'प्रमुख अनाज (कारोबार अनुसार)' : 'Top Grains by Volume';
  String get noGrainTxYet => isHindi
      ? 'अभी तक कोई अनाज लेन-देन दर्ज नहीं हुआ।'
      : 'No grain transactions recorded yet.';

  // ── Market Insights & Customer Intelligence ───────────────────────────────
  String get liveWeatherSoil =>
      isHindi ? 'ताज़ा मौसम और मिट्टी' : 'Live Weather & Soil';
  String get mspReferenceTitle =>
      isHindi ? 'भारत अनाज MSP भाव संदर्भ' : 'India Grain MSP Reference';
  String get mspReferenceSub => isHindi
      ? 'सरकारी MSP प्रति क्विंटल (CACP/PIB)। स्थानीय मंडी भाव अलग हो सकते हैं।'
      : 'Official Govt. MSP per quintal (CACP/PIB). Local mandi spot rates vary.';
  String get eximPolicyTitle =>
      isHindi ? 'आयात और निर्यात नीति (भारत)' : 'Import & Export Policy (India)';
  String get eximPolicySub => isHindi
      ? 'घरेलू अनाज आपूर्ति और भाव को प्रभावित करने वाले DGFT नियम।'
      : 'DGFT trade regulations shaping domestic grain supply & pricing.';
  String get govtSchemesTitle =>
      isHindi ? 'सरकारी योजनाएं' : 'Government Schemes';
  String get govtSchemesSub => isHindi
      ? 'किसानों, मंडियों और भंडारण के लिए प्रमुख केंद्रीय योजनाएं।'
      : 'Key central support programs for farmers, mandis, and storage.';

  String get healthScoreLabel => isHindi ? 'स्वास्थ्य स्कोर' : 'Health Score';
  String get scoreBreakdownLabel =>
      isHindi ? 'स्कोर विवरण' : 'Score Breakdown';
  String get paymentDisciplineLabel =>
      isHindi ? 'भुगतान अनुशासन' : 'Payment Discipline';
  String get businessVolumeLabel =>
      isHindi ? 'व्यापार मात्रा' : 'Business Volume';
  String get orderFrequencyLabel =>
      isHindi ? 'ऑर्डर आवृत्ति' : 'Order Frequency';
  String get relationshipAgeLabel =>
      isHindi ? 'संबंध अवधि' : 'Relationship Age';
  String get keyMetricsLabel => isHindi ? 'मुख्य आंकड़े' : 'Key Metrics';
  String get riskFactorsLabel => isHindi ? 'जोखिम बिंदु' : 'Risk Factors';

  // ── Export, Backup & Profile ──────────────────────────────────────────────
  String get timePeriodLabel => isHindi ? 'समय अवधि' : 'TIME PERIOD';
  String get paymentStatusSectionLabel =>
      isHindi ? 'भुगतान स्थिति' : 'PAYMENT STATUS';
  String get grainTypeSectionLabel => isHindi ? 'अनाज प्रकार' : 'GRAIN TYPE';
  String get paymentMethodSectionLabel =>
      isHindi ? 'भुगतान तरीका' : 'PAYMENT METHOD';
  String get exportPdfBtn => isHindi ? 'PDF एक्सपोर्ट करें' : 'Export PDF';
  String get exportExcelBtn =>
      isHindi ? 'Excel एक्सपोर्ट करें' : 'Export Excel';
  String get backupNowBtn => isHindi ? 'अभी बैकअप लें' : 'Backup Now';
  String get restoreBackupBtn =>
      isHindi ? 'बैकअप रीस्टोर करें' : 'Restore Backup';
  String get editProfileTitle =>
      isHindi ? 'प्रोफ़ाइल संपादित करें' : 'Edit Profile';
  String get saveProfileBtn => isHindi ? 'प्रोफ़ाइल सहेजें' : 'Save Profile';
}
