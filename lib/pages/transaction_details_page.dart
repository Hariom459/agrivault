import 'dart:io';
import 'dart:ui' as ui;
import 'dart:typed_data';
import 'package:agrivault/models/transaction_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class TransactionDetailsPage extends StatefulWidget {
  final Transaction transaction;

  const TransactionDetailsPage({super.key, required this.transaction});

  @override
  State<TransactionDetailsPage> createState() => _TransactionDetailsPageState();
}

class _TransactionDetailsPageState extends State<TransactionDetailsPage> {
  final GlobalKey _globalKey = GlobalKey();

  void _shareTransactionDetails() async {
    try {
      RenderRepaintBoundary boundary =
          _globalKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
      
      ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      ByteData? byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      Uint8List pngBytes = byteData!.buffer.asUint8List();

      final directory = await getTemporaryDirectory();
      final imagePath = await File('${directory.path}/transaction_details.png').create();
      await imagePath.writeAsBytes(pngBytes);

      await Share.shareXFiles(
        [XFile(imagePath.path)],
        text: 'Transaction details for ${widget.transaction.customerName}:'
      );
    } catch (e) {
      // ✨ FIX: Added a 'mounted' check to prevent a crash.
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error sharing transaction: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasExtraCharges = (widget.transaction.labourQty ?? 0) > 0 ||
        (widget.transaction.ppBags ?? 0) > 0 ||
        (widget.transaction.medBalls ?? 0) > 0;
    
    return Scaffold(
      backgroundColor: const Color(0xFFF1E4D9),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF454343)),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Transaction Details',
          style: TextStyle(color: Color(0xFF454343), fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _shareTransactionDetails,
        backgroundColor: const Color(0xFFDB944B),
        tooltip: 'Share Transaction',
        child: const Icon(Icons.share, color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: RepaintBoundary(
          key: _globalKey,
          child: Container(
            padding: const EdgeInsets.all(20.0),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(widget.transaction),
                const Divider(height: 30, thickness: 1),
                
                _buildDetailRow('Customer Name:', widget.transaction.customerName),
                _buildDetailRow('Grain Type:', widget.transaction.grainType),
                _buildDetailRow('Quantity (Quintals):', widget.transaction.quantity.toString()),
                if (widget.transaction.chargesPerQuintal != null)
                  _buildDetailRow('Charges (per Quintal):', '₹${widget.transaction.chargesPerQuintal}'),
                _buildDetailRow('Payment Method:', widget.transaction.paymentMethod),
                
                if (hasExtraCharges) ...[
                  const Divider(height: 30, thickness: 1),
                  const Text(
                    'Extra Charges',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87, decoration: TextDecoration.underline),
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
                    const Text(
                      'Total Amount',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
                    ),
                    Text(
                      '₹${widget.transaction.totalAmount.toStringAsFixed(2)}',
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFFDB944B)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(Transaction transaction) {
    ImageProvider image;
    if (transaction.userProfileImagePath != null && transaction.userProfileImagePath!.isNotEmpty) {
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
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    transaction.userName ?? 'User Name',
                    style: const TextStyle(fontSize: 15, color: Colors.black54),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Center(
          child: Text(
            DateFormat('EEEE, dd MMMM yyyy - hh:mm a').format(transaction.date),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFFDB944B)),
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
          Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: Colors.black54)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(value, textAlign: TextAlign.end, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.black87)),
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
          Text(label, style: const TextStyle(fontSize: 15, color: Colors.black54)),
          Text('$qty x ₹$amt = ₹${qty * amt}', style: const TextStyle(fontSize: 15, color: Colors.black87, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}
