import 'package:agrivault/models/transaction_model.dart';
import 'package:agrivault/services/database_helper.dart';
import 'package:agrivault/services/payment_service.dart';
import 'package:agrivault/widgets/app_back_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:animated_custom_dropdown/custom_dropdown.dart';
import 'package:agrivault/pages/style_pages/styled_components.dart';
import 'package:agrivault/providers/locale_provider.dart';
import 'package:agrivault/providers/profile_provider.dart';
import 'package:agrivault/utils/app_strings.dart';
import 'package:provider/provider.dart';
import 'package:agrivault/utils/app_constants.dart';
import 'package:google_fonts/google_fonts.dart';

class TransactionPage extends StatefulWidget {
  final Future<void> Function(Transaction) onSave;
  final TransactionMode mode;
  final Transaction? existingTransaction;

  const TransactionPage({
    super.key,
    required this.onSave,
    this.mode = TransactionMode.general,
    this.existingTransaction,
  });

  @override
  State<TransactionPage> createState() => _TransactionPageState();
}

class _TransactionPageState extends State<TransactionPage> {
  static const String _customGrainOption = 'Other (Custom)';

  final TextEditingController customerNameController = TextEditingController();
  final TextEditingController customGrainController = TextEditingController();
  final TextEditingController quantityController = TextEditingController();
  final TextEditingController chargesController = TextEditingController();
  final TextEditingController labourQtyController = TextEditingController();
  final TextEditingController labourAmtController = TextEditingController();

  final TextEditingController ppBagsController = TextEditingController();
  final TextEditingController ppAmtController = TextEditingController();
  final TextEditingController medBallsController = TextEditingController();
  final TextEditingController medAmtController = TextEditingController();
  final TextEditingController transactionNoteController = TextEditingController();
  bool _showPaymentNotes = false;
  bool _isSaving = false;
  double totalAmount = 0;
  String selectedGrain = "Grain type";
  String selectedPayment = "Select";
  TradeDirection _tradeDirection = TradeDirection.sale;
  List<String> customerSuggestions = [];
  final grains = const [
    "Wheat (गेहूँ)",
    "Toor Dal (तुअर दाल)",
    "Sorghum (ज्वार)",
    "Chickpeas (चना)",
    "Pearl Millet (बाजरा)",
    "Maize (मक्का)",
    "Soybean (सोयाबीन)",
    _customGrainOption,
  ];
  final payments = const ["Cash", "Cheque", "Online", "Credit"];

  bool get isCleaningWork => widget.mode == TransactionMode.cleaningPackaging;
  bool get isEditing => widget.existingTransaction != null;

  CustomDropdownDecoration _dropdownDecoration(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final borderColor = isDark ? theme.dividerColor : kPrimary;
    final radius = BorderRadius.circular(8);

    return CustomDropdownDecoration(
      closedFillColor: theme.cardColor,
      expandedFillColor: theme.cardColor,
      closedBorder: Border.all(color: borderColor),
      expandedBorder: Border.all(
        color: kPrimary,
      ),
      closedBorderRadius: radius,
      expandedBorderRadius: radius,
      hintStyle: GoogleFonts.inter(
        color: theme.colorScheme.onSurface.withValues(alpha: 0.52),
        fontSize: 14.5,
      ),
      headerStyle: GoogleFonts.inter(
        color: theme.colorScheme.onSurface,
        fontSize: 15,
        fontWeight: FontWeight.w500,
      ),
      listItemStyle: GoogleFonts.inter(
        color: theme.colorScheme.onSurface,
        fontSize: 14.5,
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _prefillIfEditing();
    _loadCustomerSuggestions();
  }

  void _prefillIfEditing() {
    final tx = widget.existingTransaction;
    if (tx == null) return;

    customerNameController.text = tx.customerName;
    if (grains.contains(tx.grainType) && tx.grainType != _customGrainOption) {
      selectedGrain = tx.grainType;
    } else {
      selectedGrain = _customGrainOption;
      customGrainController.text = tx.grainType;
    }
    quantityController.text = tx.quantity == tx.quantity.toInt()
        ? tx.quantity.toInt().toString()
        : tx.quantity.toString();
    if (tx.chargesPerQuintal != null) {
      chargesController.text = tx.chargesPerQuintal == tx.chargesPerQuintal!.toInt()
          ? tx.chargesPerQuintal!.toInt().toString()
          : tx.chargesPerQuintal.toString();
    }
    if (payments.contains(tx.paymentMethod)) {
      selectedPayment = tx.paymentMethod;
    }
    if (tx.tradeDirection != null) {
      _tradeDirection = tx.tradeDirection!;
    }
    if (tx.labourQty != null) {
      labourQtyController.text = tx.labourQty == tx.labourQty!.toInt()
          ? tx.labourQty!.toInt().toString()
          : tx.labourQty.toString();
    }
    if (tx.labourAmt != null) {
      labourAmtController.text = tx.labourAmt == tx.labourAmt!.toInt()
          ? tx.labourAmt!.toInt().toString()
          : tx.labourAmt.toString();
    }
    if (tx.ppBags != null) ppBagsController.text = tx.ppBags.toString();
    if (tx.ppAmt != null) ppAmtController.text = tx.ppAmt.toString();
    if (tx.medBalls != null) medBallsController.text = tx.medBalls.toString();
    if (tx.medAmt != null) medAmtController.text = tx.medAmt.toString();
    if (tx.transactionNote != null && tx.transactionNote!.isNotEmpty) {
      transactionNoteController.text = tx.transactionNote!;
      _showPaymentNotes = true;
    }
    totalAmount = tx.totalAmount;
  }

  @override
  void dispose() {
    customerNameController.dispose();
    customGrainController.dispose();
    quantityController.dispose();
    chargesController.dispose();
    labourQtyController.dispose();
    labourAmtController.dispose();

    ppBagsController.dispose();
    ppAmtController.dispose();
    medBallsController.dispose();
    medAmtController.dispose();
    transactionNoteController.dispose();
    super.dispose();
  }

  Future<void> _loadCustomerSuggestions() async {
    final names = await DatabaseHelper().getCustomerNameSuggestions();
    if (mounted) {
      setState(() {
        customerSuggestions = names;
      });
    }
  }

  void calculateTotal() {
    final qty = double.tryParse(quantityController.text) ?? 0.0;
    final charge = double.tryParse(chargesController.text) ?? 0.0;
    final labourQty = double.tryParse(labourQtyController.text) ?? 0.0;
    final labourAmt = double.tryParse(labourAmtController.text) ?? 0.0;

    final ppBags = int.tryParse(ppBagsController.text) ?? 0;
    final ppAmt = int.tryParse(ppAmtController.text) ?? 0;
    final medBalls = int.tryParse(medBallsController.text) ?? 0;
    final medAmt = int.tryParse(medAmtController.text) ?? 0;
    double extra = (ppBags * ppAmt) + (medBalls * medAmt).toDouble();
    if (widget.mode == TransactionMode.grainTrade) {
      extra += (labourQty * labourAmt);
    }
    final total = (qty * charge) + extra;
    setState(() {
      totalAmount = total.toDouble();
    });
  }

  Future<void> _saveTransaction() async {
    if (_isSaving) return;

    final strings = AppStrings(isHindi: context.read<LocaleProvider>().isHindi);
    final customerName = customerNameController.text.trim();
    final qty = double.tryParse(quantityController.text.trim()) ?? 0.0;
    final resolvedGrain = selectedGrain == _customGrainOption
        ? customGrainController.text.trim()
        : selectedGrain;

    if (customerName.isEmpty ||
        selectedGrain == "Grain type" ||
        resolvedGrain.isEmpty ||
        quantityController.text.trim().isEmpty ||
        qty <= 0 ||
        selectedPayment == "Select") {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(strings.fillRequiredFieldsMsg),
          backgroundColor: Colors.red));
      return;
    }

    // Ensure total reflects any entered extra charges before saving
    calculateTotal();

    setState(() => _isSaving = true);

    final profileProvider =
        Provider.of<ProfileProvider>(context, listen: false);

    final existing = widget.existingTransaction;
    final now = DateTime.now();
    final payStatus = existing?.paymentStatus ??
        PaymentService.initialStatusForMethod(selectedPayment);
    final amtPaid = existing?.amountPaid ??
        PaymentService.initialAmountPaid(selectedPayment, totalAmount);
    final outstanding = existing?.outstandingAmount ??
        PaymentService.initialOutstandingAmount(selectedPayment, totalAmount);
    final transactionNote = transactionNoteController.text.trim().isEmpty
        ? null
        : transactionNoteController.text.trim();

    final newTransaction = Transaction(
      id: existing?.id,
      partyId: existing?.partyId,
      mode: widget.mode,
      tradeDirection: widget.mode == TransactionMode.grainTrade
          ? _tradeDirection
          : null,
      customerName: customerName,
      grainType: resolvedGrain,
      quantity: qty,
      paymentMethod: selectedPayment,
      totalAmount: totalAmount,
      date: existing?.date ?? now,
      labourQty: widget.mode == TransactionMode.grainTrade ? double.tryParse(labourQtyController.text) : null,
      labourAmt: widget.mode == TransactionMode.grainTrade ? double.tryParse(labourAmtController.text) : null,
      ppBags: int.tryParse(ppBagsController.text),
      ppAmt: int.tryParse(ppAmtController.text),
      medBalls: int.tryParse(medBallsController.text),
      medAmt: int.tryParse(medAmtController.text),
      userName: existing?.userName ?? profileProvider.displayName,
      companyName: existing?.companyName ?? profileProvider.companyName,
      userProfileImagePath: existing?.userProfileImagePath ?? profileProvider.profileImagePath,
      chargesPerQuintal: double.tryParse(chargesController.text),
      // Payment tracking fields
      paymentStatus: payStatus,
      amountPaid: amtPaid,
      outstandingAmount: outstanding,
      legacyPaidBaseline: existing?.legacyPaidBaseline,
      paymentReceivedDate: existing?.paymentReceivedDate ??
          (payStatus == PaymentStatus.paid ? now : null),
      paymentNotes: existing?.paymentNotes,
      transactionNote: transactionNote,
      // Audit trail
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
      paymentReceivedAt: existing?.paymentReceivedAt ??
          (payStatus == PaymentStatus.paid ? now : null),
    );

    try {
      await widget.onSave(newTransaction);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(isEditing ? strings.txUpdatedMsg : strings.txSavedMsg),
          backgroundColor: Colors.green));
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Failed to save transaction: $e'),
          backgroundColor: Colors.red));
    }
  }

  Future<void> showMoreOptionsModal(BuildContext context) async {
    final strings = AppStrings(isHindi: context.read<LocaleProvider>().isHindi);
    await showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(25),
            border: Border.all(color: kPrimary, width: 2),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                isCleaningWork
                    ? strings.serviceExtrasTitle
                    : strings.extraChargesTitle,
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                    color: kPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    decoration: TextDecoration.underline),
              ),
              const SizedBox(height: 10),
              // Labour charges: only for Grain Trade
              if (widget.mode == TransactionMode.grainTrade)
                OptionRow(
                    label: strings.extraLabourLabel,
                    leftCtrl: labourQtyController,
                    rightCtrl: labourAmtController,
                    leftHint: strings.quantityWord,
                    rightHint: strings.amountWord,
                    allowDecimal: true),

              // PP Bags + Medicine Ball: only for Cleaning Work
              // Hidden for Grain Trade to keep the workflow clean.
              // Existing historical records that have these values remain readable.
              if (isCleaningWork) ...[
                OptionRow(
                    label: strings.ppBagsLabel,
                    leftCtrl: ppBagsController,
                    rightCtrl: ppAmtController,
                    leftHint: strings.bagsHint,
                    rightHint: strings.amountWord),
                OptionRow(
                    label: strings.medicineBallLabel,
                    leftCtrl: medBallsController,
                    rightCtrl: medAmtController,
                    leftHint: strings.ballsHint,
                    rightHint: strings.amountWord),
              ],
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    calculateTotal();
                    Navigator.of(context).pop();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kPrimary,
                    foregroundColor: const Color.fromARGB(255, 255, 255, 255),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  child: Text(strings.ok,
                      style: GoogleFonts.inter(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600)),
                ),
              )
            ],
          ),
        ),
      ),
    );
    if (mounted) calculateTotal();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final bool isPurchaseTrade = widget.mode == TransactionMode.grainTrade &&
        _tradeDirection == TradeDirection.purchase;
    final bool isSaleTrade = widget.mode == TransactionMode.grainTrade &&
        _tradeDirection == TradeDirection.sale;

    final String counterpartyLabel = isCleaningWork
        ? strings.farmerCustomerLabel
        : isPurchaseTrade
            ? strings.supplierFarmerLabel
            : strings.customerBuyerLabel;
    final String counterpartyHint = isCleaningWork
        ? strings.enterFarmerHint
        : isPurchaseTrade
            ? strings.enterSupplierHint
            : strings.enterCustomerHint;
    final String paymentFieldLabel = isPurchaseTrade
        ? strings.paymentPaidViaLabel
        : isSaleTrade
            ? strings.paymentReceivedViaLabel
            : strings.paymentLabel;
    final String totalRowLabel = isPurchaseTrade
        ? strings.totalPayableCaps
        : isSaleTrade
            ? strings.totalReceivableCaps
            : strings.totalAmountCaps;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Text(
          strings.formTitle(widget.mode, isEditing),
          style: GoogleFonts.inter(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.onSurface),
        ),
        centerTitle: true,
        leading: const Padding(
          padding: EdgeInsets.only(left: 16, top: 8, bottom: 8),
          child: AppBackButton(),
        ),
        actions: [
          Consumer<ProfileProvider>(
            builder: (context, profileProvider, child) {
              return GestureDetector(
                onTap: () => Navigator.pushNamed(context, '/info',
                    arguments: 'transaction'),
                child: Container(
                  width: 52,
                  height: 52,
                  margin: const EdgeInsets.only(right: 12),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: kPrimary),
                    image: DecorationImage(
                      image: profileProvider.userImage,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.mode == TransactionMode.grainTrade) ...[
              StyledLabel(text: strings.tradeTypeLabel),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: _TradeDirectionPill(
                      label: strings.salePillLabel,
                      icon: Icons.arrow_upward_rounded,
                      selected: _tradeDirection == TradeDirection.sale,
                      accent: kSuccessGreen,
                      onTap: () => setState(
                          () => _tradeDirection = TradeDirection.sale),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _TradeDirectionPill(
                      label: strings.purchasePillLabel,
                      icon: Icons.arrow_downward_rounded,
                      selected: _tradeDirection == TradeDirection.purchase,
                      accent: const Color(0xFF1E88E5),
                      onTap: () => setState(
                          () => _tradeDirection = TradeDirection.purchase),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
            ],
            StyledLabel(text: counterpartyLabel),
            const SizedBox(height: 6),
            CustomerNameAutocomplete(
              controller: customerNameController,
              suggestions: customerSuggestions,
              hint: counterpartyHint,
            ),
            const SizedBox(height: 18),
            StyledLabel(text: strings.grainTypeLabel),
            const SizedBox(height: 6),
            CustomDropdown<String>(
              hintText: strings.selectGrainHint,
              items: grains,
              initialItem: selectedGrain == "Grain type" ? null : selectedGrain,
              onChanged: (value) {
                setState(() {
                  selectedGrain = value!;
                });
              },
              decoration: _dropdownDecoration(context),
            ),
            if (selectedGrain == _customGrainOption) ...[
              const SizedBox(height: 10),
              StyledTextField(
                controller: customGrainController,
                hint: strings.customGrainHint,
              ),
            ],
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      StyledLabel(
                          text: isCleaningWork
                              ? strings.rawQuantityLabel
                              : strings.quantityLabel),
                      const SizedBox(height: 6),
                      StyledNumberField(
                          controller: quantityController,
                          hint: "0",
                          onChanged: (_) => calculateTotal(),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                                RegExp(r'^\d+\.?\d*')),
                          ]),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      StyledLabel(text: paymentFieldLabel),
                      const SizedBox(height: 6),
                      CustomDropdown<String>(
                        hintText: strings.selectPaymentHint,
                        items: payments,
                        initialItem: selectedPayment == "Select"
                            ? null
                            : selectedPayment,
                        headerBuilder: (ctx, item, enabled) => Text(
                          strings.paymentMethodLabel(item),
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            color: Theme.of(ctx).colorScheme.onSurface,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        listItemBuilder: (ctx, item, isSelected, onItemSelect) =>
                            Text(
                          strings.paymentMethodLabel(item),
                          style: GoogleFonts.inter(
                            color: Theme.of(ctx).colorScheme.onSurface,
                            fontSize: 14.5,
                            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                          ),
                        ),
                        onChanged: (value) {
                          setState(() {
                            selectedPayment = value!;
                          });
                        },
                        decoration: _dropdownDecoration(context),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (widget.mode == TransactionMode.grainTrade &&
                selectedPayment != "Select") ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: (isPurchaseTrade
                          ? const Color(0xFF1E88E5)
                          : kSuccessGreen)
                      .withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(
                      isPurchaseTrade
                          ? Icons.arrow_circle_up_outlined
                          : Icons.arrow_circle_down_outlined,
                      size: 15,
                      color: isPurchaseTrade
                          ? const Color(0xFF1E88E5)
                          : kSuccessGreen,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        _paymentFlowHint(
                          strings,
                          isPurchase: isPurchaseTrade,
                          method: selectedPayment,
                        ),
                        style: GoogleFonts.inter(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color: isPurchaseTrade
                              ? const Color(0xFF1E88E5)
                              : kSuccessGreen,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 18),
            StyledLabel(
                text: isCleaningWork
                    ? strings.cleaningChargesLabel
                    : strings.rateChargesLabel),
            const SizedBox(height: 6),
            StyledNumberField(
                controller: chargesController,
                hint: "0",
                onChanged: (_) => calculateTotal(),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d*'))
                ]),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Payment notes toggle (R4: free-text field)
                GestureDetector(
                  onTap: () => setState(() => _showPaymentNotes = !_showPaymentNotes),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: _showPaymentNotes
                          ? kPrimary.withValues(alpha: 0.10)
                          : Theme.of(context).cardColor,
                      border: Border.all(
                          color: _showPaymentNotes
                              ? kPrimary
                              : kPrimary.withValues(alpha: 0.30)),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _showPaymentNotes
                              ? Icons.note_alt
                              : Icons.note_alt_outlined,
                          color: kPrimary,
                          size: 16,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          strings.addNoteBtn,
                          style: GoogleFonts.inter(
                            color: kPrimary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Extra charges modal button
                GestureDetector(
                  onTap: () => showMoreOptionsModal(context),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      border: Border.all(color: kPrimary),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Image.asset('lib/assets/dots.png', width: 22),
                        const SizedBox(width: 6),
                        Text(
                          isCleaningWork
                              ? strings.serviceExtrasBtn
                              : strings.extraChargesBtn,
                          style: const TextStyle(
                            color: kPrimary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            // ── Payment notes field (R4: free-text, expanded on demand) ──
            if (_showPaymentNotes) ...[
              const SizedBox(height: 12),
              StyledLabel(text: strings.paymentNotesLabel),
              const SizedBox(height: 6),
              TextField(
                controller: transactionNoteController,
                maxLines: 3,
                style: GoogleFonts.inter(
                    color: Theme.of(context).colorScheme.onSurface, fontSize: 14),
                decoration: InputDecoration(
                  hintText: strings.paymentNotesHint,
                  hintStyle: GoogleFonts.inter(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.38),
                    fontSize: 13,
                  ),
                  filled: true,
                  fillColor: Theme.of(context).cardColor,
                  isDense: true,
                  contentPadding: const EdgeInsets.all(12),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide:
                        BorderSide(color: kPrimary.withValues(alpha: 0.25)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: kPrimary, width: 1.5),
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide:
                        BorderSide(color: kPrimary.withValues(alpha: 0.25)),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            const StyledDivider(),
            const SizedBox(height: 8),
            StyledTotalRow(amount: totalAmount, label: totalRowLabel),
            const SizedBox(height: 24),
            StyledActionButton(
                label: isEditing ? strings.update : strings.save,
                iconAsset: 'lib/assets/save.png',
                isLoading: _isSaving,
                onPressed: _saveTransaction),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  String _paymentFlowHint(
    AppStrings strings, {
    required bool isPurchase,
    required String method,
  }) {
    final isCredit = method.toLowerCase() == 'credit';
    if (strings.isHindi) {
      if (isPurchase) {
        return isCredit
            ? 'खरीद उधार: यह राशि सप्लायर को बाद में देय (बाकी देना) में जुड़ेगी।'
            : 'खरीद भुगतान ($method): नकद/बैंक खर्च के रूप में तुरंत दर्ज होगा।';
      }
      return isCredit
          ? 'बिक्री उधार: यह राशि ग्राहक से प्राप्य (बाकी लेना) में जुड़ेगी।'
          : 'बिक्री प्राप्ति ($method): नकद/बैंक आय के रूप में तुरंत दर्ज होगा।';
    }
    if (isPurchase) {
      return isCredit
          ? 'Credit Purchase: tracked as Payable Due (you owe the supplier).'
          : 'Cash Out ($method): recorded as immediate payment given for stock.';
    }
    return isCredit
        ? 'Credit Sale: tracked as Receivable Due (customer owes you).'
        : 'Cash In ($method): recorded as immediate payment received for sale.';
  }
}

class _TradeDirectionPill extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  const _TradeDirectionPill({
    required this.label,
    required this.icon,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
        decoration: BoxDecoration(
          color: selected ? accent.withValues(alpha: 0.14) : theme.cardColor,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? accent : kPrimary.withValues(alpha: 0.22),
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected
                  ? accent
                  : theme.colorScheme.onSurface.withValues(alpha: 0.50),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: selected
                      ? accent
                      : theme.colorScheme.onSurface.withValues(alpha: 0.65),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class OptionRow extends StatelessWidget {
  final String label;
  final TextEditingController leftCtrl;
  final TextEditingController rightCtrl;
  final String leftHint;
  final String rightHint;
  final bool allowDecimal;

  const OptionRow(
      {super.key,
      required this.label,
      required this.leftCtrl,
      required this.rightCtrl,
      required this.leftHint,
      this.rightHint = "Amount",
      this.allowDecimal = false});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        StyledLabel(text: label),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
                child: StyledNumberField(
                    controller: leftCtrl,
                    hint: leftHint,
                    inputFormatters: allowDecimal
                        ? [FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d*'))]
                        : [FilteringTextInputFormatter.digitsOnly])),
            const SizedBox(width: 8),
            Expanded(
                child: StyledNumberField(
                    controller: rightCtrl,
                    hint: rightHint,
                    inputFormatters: allowDecimal
                        ? [FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d*'))]
                        : [FilteringTextInputFormatter.digitsOnly])),
          ],
        ),
        const SizedBox(height: 10),
      ],
    );
  }
}

class CustomerNameAutocomplete extends StatefulWidget {
  final TextEditingController controller;
  final List<String> suggestions;
  final String hint;

  const CustomerNameAutocomplete({
    super.key,
    required this.controller,
    required this.suggestions,
    required this.hint,
  });

  @override
  State<CustomerNameAutocomplete> createState() =>
      _CustomerNameAutocompleteState();
}

class _CustomerNameAutocompleteState extends State<CustomerNameAutocomplete> {
  late final TextEditingController _fieldController;
  late final FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _fieldController = TextEditingController(text: widget.controller.text);
    _focusNode = FocusNode();
    _fieldController.addListener(() {
      if (widget.controller.text != _fieldController.text) {
        widget.controller.text = _fieldController.text;
      }
    });
  }

  @override
  void dispose() {
    _fieldController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RawAutocomplete<String>(
      textEditingController: _fieldController,
      focusNode: _focusNode,
      optionsBuilder: (textEditingValue) {
        final query = textEditingValue.text.trim().toLowerCase();
        if (query.isEmpty) {
          return const Iterable<String>.empty();
        }
        return widget.suggestions.where(
          (name) => name.toLowerCase().contains(query),
        );
      },
      onSelected: (value) {
        _fieldController.text = value;
        widget.controller.text = value;
      },
      fieldViewBuilder: (context, textController, focusNode, onSubmitted) {
        return SizedBox(
          height: 43,
          child: TextField(
            controller: textController,
            focusNode: focusNode,
            style: GoogleFonts.inter(
              color: Theme.of(context).colorScheme.onSurface,
              fontSize: 15,
            ),
            decoration: styledInputDecoration(context, widget.hint).copyWith(
              suffixIcon: const Icon(
                Icons.person_search_outlined,
                color: kPrimary,
                size: 20,
              ),
            ),
          ),
        );
      },
      optionsViewBuilder: (context, onSelected, options) {
        return Align(
          alignment: Alignment.topLeft,
          child: Material(
            color: Theme.of(context).cardColor,
            elevation: 4,
            borderRadius: BorderRadius.circular(8),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 220, maxWidth: 320),
              child: ListView.builder(
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                itemCount: options.length,
                itemBuilder: (context, index) {
                  final option = options.elementAt(index);
                  return ListTile(
                    dense: true,
                    leading: const Icon(
                      Icons.history,
                      color: kPrimary,
                      size: 18,
                    ),
                    title: Text(option),
                    onTap: () => onSelected(option),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}
