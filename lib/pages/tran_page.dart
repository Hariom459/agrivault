import 'package:agrivault/models/transaction_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:animated_custom_dropdown/custom_dropdown.dart';
import 'package:agrivault/pages/style_pages/styled_components.dart';
import 'package:agrivault/providers/profile_provider.dart';
import 'package:provider/provider.dart';

class TransactionPage extends StatefulWidget {
  final void Function(Transaction) onSave;

  const TransactionPage({super.key, required this.onSave});

  @override
  State<TransactionPage> createState() => _TransactionPageState();
}

class _TransactionPageState extends State<TransactionPage> {
  final TextEditingController customerNameController = TextEditingController();
  final TextEditingController quantityController = TextEditingController();
  final TextEditingController chargesController = TextEditingController();
  final TextEditingController labourQtyController = TextEditingController();
  final TextEditingController labourAmtController = TextEditingController();
  final TextEditingController ppBagsController = TextEditingController();
  final TextEditingController ppAmtController = TextEditingController();
  final TextEditingController medBallsController = TextEditingController();
  final TextEditingController medAmtController = TextEditingController();
  double totalAmount = 0;
  String selectedGrain = "Grain type";
  String selectedPayment = "Select";
  final grains = const ["Wheat (गेहूँ)", "Toor Dal (तुअर दाल)", "Sorghum (ज्वार)", "Chickpeas (चना)", "Pearl Millet (बाजरा)", "Maize (मक्का)", "Soybean (सोयाबीन)"];
  final payments = const ["Cash", "Cheque", "Online"];

  void calculateTotal() {
    final qty = int.tryParse(quantityController.text) ?? 0;
    final charge = int.tryParse(chargesController.text) ?? 0;
    final labourQty = int.tryParse(labourQtyController.text) ?? 0;
    final labourAmt = int.tryParse(labourAmtController.text) ?? 0;
    final ppBags = int.tryParse(ppBagsController.text) ?? 0;
    final ppAmt = int.tryParse(ppAmtController.text) ?? 0;
    final medBalls = int.tryParse(medBallsController.text) ?? 0;
    final medAmt = int.tryParse(medAmtController.text) ?? 0;
    final extra = (labourQty * labourAmt) + (ppBags * ppAmt) + (medBalls * medAmt);
    final total = (qty * charge) + extra;
    setState(() {
      totalAmount = total.toDouble();
    });
  }

  void _saveTransaction() {
    if (customerNameController.text.isEmpty || selectedGrain == "Grain type" || quantityController.text.isEmpty || selectedPayment == "Select") {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please fill all required fields.'), backgroundColor: Colors.red));
      return;
    }

    // ✨ FIX: Get the current user profile from the provider
    final profileProvider = Provider.of<ProfileProvider>(context, listen: false);

    final newTransaction = Transaction(
      customerName: customerNameController.text,
      grainType: selectedGrain,
      quantity: int.tryParse(quantityController.text) ?? 0,
      paymentMethod: selectedPayment,
      totalAmount: totalAmount,
      date: DateTime.now(),
      labourQty: int.tryParse(labourQtyController.text),
      labourAmt: int.tryParse(labourAmtController.text),
      ppBags: int.tryParse(ppBagsController.text),
      ppAmt: int.tryParse(ppAmtController.text),
      medBalls: int.tryParse(medBallsController.text),
      medAmt: int.tryParse(medAmtController.text),
      // ✨ ADDED: Save the snapshot of the user's data
      userName: profileProvider.displayName,
      companyName: profileProvider.companyName,
      userProfileImagePath: profileProvider.profileImagePath,
      chargesPerQuintal: int.tryParse(chargesController.text),
    );
    widget.onSave(newTransaction);
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Transaction Saved Successfully!'), backgroundColor: Colors.green));
    Navigator.pop(context);
  }

  void showMoreOptionsModal(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: kCardBackground, borderRadius: BorderRadius.circular(25), border: Border.all(color: kPrimaryColor, width: 2)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text("More Options", textAlign: TextAlign.center, style: TextStyle(color: kPrimaryColor, fontSize: 15, fontWeight: FontWeight.bold, decoration: TextDecoration.underline)),
              const SizedBox(height: 10),
              OptionRow(label: "Extra labour charges", leftCtrl: labourQtyController, rightCtrl: labourAmtController, leftHint: "Quantity"),
              OptionRow(label: "PP Bags", leftCtrl: ppBagsController, rightCtrl: ppAmtController, leftHint: "No. of Bags"),
              OptionRow(label: "Medicine ball", leftCtrl: medBallsController, rightCtrl: medAmtController, leftHint: "No. of balls"),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    calculateTotal();
                    Navigator.of(context).pop();
                  },
                  style: filledBtn,
                  child: const Text("OK", style: buttonTextStyle),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: const Text("Transaction", style: TextStyle(fontSize: 25, fontWeight: FontWeight.w500, color: Colors.black)),
        centerTitle: true,
        leading: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Padding(
            padding: const EdgeInsets.only(left: 16),
            child: Image.asset('lib/assets/back_arrow.png', width: 24),
          ),
        ),
        actions: [
          Consumer<ProfileProvider>(
            builder: (context, profileProvider, child) {
              return GestureDetector(
                onTap: () => Navigator.pushNamed(context, '/info', arguments: 'transaction'),
                child: Container(
                  width: 52,
                  height: 52,
                  margin: const EdgeInsets.only(right: 12),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: kPrimaryColor),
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
            const StyledLabel(text: "Customer Name"),
            const SizedBox(height: 6),
            StyledTextField(controller: customerNameController, hint: "Enter Customer Name", inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z\s]'))]),
            const SizedBox(height: 18),
            const StyledLabel(text: "Grain Type"),
            const SizedBox(height: 6),
            CustomDropdown<String>(
              hintText: "Select Grain",
              items: grains,
              initialItem: selectedGrain == "Grain type" ? null : selectedGrain,
              onChanged: (value) {
                setState(() {
                  selectedGrain = value!;
                });
              },
              decoration: CustomDropdownDecoration(
                closedFillColor: kFieldBackground,
                closedBorder: Border.all(color: kPrimaryColor),
                expandedBorder: Border.all(color: kPrimaryColor),
                closedBorderRadius: BorderRadius.circular(8),
                expandedBorderRadius: BorderRadius.circular(8),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const StyledLabel(text: "Quantity"),
                      const SizedBox(height: 6),
                      StyledNumberField(controller: quantityController, hint: "0", onChanged: (_) => calculateTotal(), inputFormatters: [FilteringTextInputFormatter.digitsOnly]),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const StyledLabel(text: "Payment"),
                      const SizedBox(height: 6),
                      CustomDropdown<String>(
                        hintText: "Select Payment",
                        items: payments,
                        initialItem: selectedPayment == "Select" ? null : selectedPayment,
                        onChanged: (value) {
                          setState(() {
                            selectedPayment = value!;
                          });
                        },
                        decoration: CustomDropdownDecoration(
                          closedFillColor: kFieldBackground,
                          closedBorder: Border.all(color: kPrimaryColor),
                          expandedBorder: Border.all(color: kPrimaryColor),
                          closedBorderRadius: BorderRadius.circular(8),
                          expandedBorderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            const StyledLabel(text: "Charges (per Quintal)"),
            const SizedBox(height: 6),
            StyledNumberField(controller: chargesController, hint: "0", onChanged: (_) => calculateTotal(), inputFormatters: [FilteringTextInputFormatter.digitsOnly]),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: GestureDetector(
                onTap: () => showMoreOptionsModal(context),
                child: Image.asset('lib/assets/dots.png', width: 32),
              ),
            ),
            const SizedBox(height: 16),
            const StyledDivider(),
            const SizedBox(height: 8),
            StyledTotalRow(amount: totalAmount),
            const SizedBox(height: 24),
            StyledActionButton(label: "Save", iconAsset: 'lib/assets/save.png', onPressed: _saveTransaction),
            const SizedBox(height: 20),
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

  const OptionRow({super.key, required this.label, required this.leftCtrl, required this.rightCtrl, required this.leftHint});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        StyledLabel(text: label),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(child: StyledNumberField(controller: leftCtrl, hint: leftHint, inputFormatters: [FilteringTextInputFormatter.digitsOnly])),
            const SizedBox(width: 8),
            Expanded(child: StyledNumberField(controller: rightCtrl, hint: "Amount", inputFormatters: [FilteringTextInputFormatter.digitsOnly])),
          ],
        ),
        const SizedBox(height: 10),
      ],
    );
  }
}
