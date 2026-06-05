import 'dart:io';
import 'dart:ui' as ui;
import 'dart:typed_data';
import 'package:agrivault/models/transaction_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:agrivault/utils/app_constants.dart';

class TransactionDetailsPage extends StatefulWidget {
  final Transaction transaction;

  const TransactionDetailsPage({super.key, required this.transaction});

  @override
  State<TransactionDetailsPage> createState() => _TransactionDetailsPageState();
}

class _TransactionDetailsPageState extends State<TransactionDetailsPage>
    with SingleTickerProviderStateMixin {
  final GlobalKey _globalKey = GlobalKey();
  bool _entranceComplete = false;

  late AnimationController _fabController;
  late Animation<double> _fabScale;

  @override
  void initState() {
    super.initState();
    _fabController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _fabScale = CurvedAnimation(
      parent: _fabController,
      curve: Curves.elasticOut,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() => _entranceComplete = true);
        Future.delayed(const Duration(milliseconds: 350), () {
          if (mounted) _fabController.forward();
        });
      }
    });
  }

  @override
  void dispose() {
    _fabController.dispose();
    super.dispose();
  }

  void _shareTransactionDetails() async {
    try {
      RenderRepaintBoundary boundary = _globalKey.currentContext!
          .findRenderObject() as RenderRepaintBoundary;

      ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      ByteData? byteData =
          await image.toByteData(format: ui.ImageByteFormat.png);
      Uint8List pngBytes = byteData!.buffer.asUint8List();

      final directory = await getTemporaryDirectory();
      final imagePath =
          await File('${directory.path}/transaction_details.png').create();
      await imagePath.writeAsBytes(pngBytes);

      await Share.shareXFiles([XFile(imagePath.path)],
          text: 'Transaction details for ${widget.transaction.customerName}:');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error sharing transaction: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasExtraCharges = (widget.transaction.labourQty ?? 0) > 0 ||
        (widget.transaction.ppBags ?? 0) > 0 ||
        (widget.transaction.medBalls ?? 0) > 0;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back,
              color: theme.colorScheme.onSurface),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Transaction Details',
          style: GoogleFonts.inter(
              color: theme.colorScheme.onSurface,
              fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      floatingActionButton: ScaleTransition(
        scale: _fabScale,
        child: FloatingActionButton(
          onPressed: _shareTransactionDetails,
          backgroundColor: kPrimary,
          tooltip: 'Share Transaction',
          child: const Icon(Icons.share, color: Colors.white),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: AnimatedOpacity(
          opacity: _entranceComplete ? 1.0 : 0.0,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOut,
          child: AnimatedSlide(
            offset:
                _entranceComplete ? Offset.zero : const Offset(0, 0.03),
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeOut,
            child: RepaintBoundary(
              key: _globalKey,
              child: Container(
                padding: const EdgeInsets.all(20.0),
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(widget.transaction),
                    const Divider(height: 30, thickness: 1),
                    _buildDetailRow(
                        'Entry Type:', widget.transaction.mode.label),
                    _buildDetailRow('Customer Name:',
                        widget.transaction.customerName),
                    _buildDetailRow(
                        'Grain Type:', widget.transaction.grainType),
                    _buildDetailRow('Quantity (Quintals):',
                        widget.transaction.quantity.toString()),
                    if (widget.transaction.chargesPerQuintal != null)
                      _buildDetailRow('Charges (per Quintal):',
                          '₹${widget.transaction.chargesPerQuintal}'),
                    _buildDetailRow('Payment Method:',
                        widget.transaction.paymentMethod),
                    if (hasExtraCharges) ...[
                      const Divider(height: 30, thickness: 1),
                      Text(
                        'Extra Charges',
                        style: GoogleFonts.inter(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            decoration: TextDecoration.underline),
                      ),
                      const SizedBox(height: 10),
                      if ((widget.transaction.labourQty ?? 0) > 0)
                        _buildExtraChargeRow(
                          'Labour:',
                          widget.transaction.labourQty ?? 0,
                          widget.transaction.labourAmt ?? 0,
                        ),
                      if ((widget.transaction.ppBags ?? 0) > 0)
                        _buildExtraChargeRow(
                          'PP Bags:',
                          widget.transaction.ppBags ?? 0,
                          widget.transaction.ppAmt ?? 0,
                        ),
                      if ((widget.transaction.medBalls ?? 0) > 0)
                        _buildExtraChargeRow(
                          'Medicine Balls:',
                          widget.transaction.medBalls ?? 0,
                          widget.transaction.medAmt ?? 0,
                        ),
                    ],
                    const Divider(height: 30, thickness: 1),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Total Amount',
                          style: GoogleFonts.inter(
                              fontSize: 18,
                              fontWeight: FontWeight.bold),
                        ),
                        Text(
                          '₹${widget.transaction.totalAmount.toStringAsFixed(2)}',
                          style: GoogleFonts.inter(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: kPrimary),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(Transaction transaction) {
    ImageProvider image;
    if (transaction.userProfileImagePath != null &&
        transaction.userProfileImagePath!.isNotEmpty) {
      image = FileImage(File(transaction.userProfileImagePath!));
    } else {
      image = const AssetImage('lib/assets/user_icon.png');
    }

    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 30,
              backgroundImage: image,
              backgroundColor: Colors.grey.shade200,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    transaction.companyName ?? 'Company Name',
                    style: GoogleFonts.inter(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onSurface),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    transaction.userName ?? 'User Name',
                    style: GoogleFonts.inter(
                        fontSize: 15,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.6)),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Center(
          child: Text(
            DateFormat('EEEE, dd MMMM yyyy - hh:mm a')
                .format(transaction.date),
            style: GoogleFonts.inter(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: kPrimary),
          ),
        ),
      ],
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.6))),
          const SizedBox(width: 10),
          Expanded(
            child: Text(value,
                textAlign: TextAlign.end,
                style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.onSurface)),
          ),
        ],
      ),
    );
  }

  Widget _buildExtraChargeRow(String label, int qty, int amt) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: GoogleFonts.inter(
                  fontSize: 15,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.6))),
          Text('$qty x ₹$amt = ₹${qty * amt}',
              style: GoogleFonts.inter(
                  fontSize: 15,
                  color: Theme.of(context).colorScheme.onSurface,
                  fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}
