import 'package:agrivault/models/transaction_model.dart';
import 'package:agrivault/services/database_helper.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:agrivault/providers/profile_provider.dart';
import 'package:provider/provider.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  List<Transaction> _transactions = [];
  List<Transaction> _filteredTransactions = [];
  bool _isLoading = true;

  final TextEditingController _searchController = TextEditingController();

  // ✨ ADDED: State variables to hold the selected date range
  DateTime? _fromDate;
  DateTime? _toDate;

  @override
  void initState() {
    super.initState();
    _loadTransactions();
    _searchController.addListener(_filterTransactions);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadTransactions() async {
    final data = await _dbHelper.getTransactions();
    if (mounted) {
      setState(() {
        _transactions = data;
        _filteredTransactions = data;
        _isLoading = false;
      });
    }
  }

  // ✨ UPDATED: The filter function now handles both search and date filtering
  void _filterTransactions() {
    final query = _searchController.text.toLowerCase();
    List<Transaction> tempFilteredList = List.from(_transactions);

    // Filter by search query
    if (query.isNotEmpty) {
      tempFilteredList = tempFilteredList.where((transaction) {
        final customerName = transaction.customerName.toLowerCase();
        final grainType = transaction.grainType.toLowerCase();
        final paymentMethod = transaction.paymentMethod.toLowerCase();
        return customerName.contains(query) ||
               grainType.contains(query) ||
               paymentMethod.contains(query);
      }).toList();
    }

    // Filter by date range
    if (_fromDate != null) {
      tempFilteredList = tempFilteredList.where((t) => !t.date.isBefore(_fromDate!)).toList();
    }
    if (_toDate != null) {
      // Add one day to the 'to' date to make the range inclusive
      final inclusiveToDate = _toDate!.add(const Duration(days: 1));
      tempFilteredList = tempFilteredList.where((t) => t.date.isBefore(inclusiveToDate)).toList();
    }

    setState(() {
      _filteredTransactions = tempFilteredList;
    });
  }

  // ✨ ADDED: Function to show the filter dialog
  void _showFilterDialog() async {
    final selectedDates = await showDialog<Map<String, DateTime?>>(
      context: context,
      builder: (context) => FilterDialog(
        initialFromDate: _fromDate,
        initialToDate: _toDate,
      ),
    );

    if (selectedDates != null) {
      setState(() {
        _fromDate = selectedDates['from'];
        _toDate = selectedDates['to'];
      });
      _filterTransactions();
    }
  }
  
  // ✨ ADDED: Function to clear all active filters
  void _clearFilters() {
    setState(() {
      _searchController.clear();
      _fromDate = null;
      _toDate = null;
    });
    _filterTransactions();
  }

  Future<void> _deleteTransaction(Transaction transaction) async {
    await _dbHelper.deleteTransaction(transaction.date);
    _loadTransactions();
  }

  @override
  Widget build(BuildContext context) {
    // Check if any filters are currently active
    final bool isFilterActive = _searchController.text.isNotEmpty || _fromDate != null || _toDate != null;

    return Scaffold(
      backgroundColor: const Color(0xFFF1E4D9),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 16.0, bottom: 16.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const BackArrow(),
                    const Text("History", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF454343))),
                    const UserIcon(),
                  ],
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 52,
                      decoration: const ShapeDecoration(color: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(15)))),
                      child: TextField(
                        controller: _searchController,
                        decoration: const InputDecoration(
                          hintText: 'Search for customer records...',
                          border: InputBorder.none,
                          prefixIcon: Icon(Icons.search, color: Colors.grey),
                          contentPadding: EdgeInsets.symmetric(vertical: 15),
                        ),
                        style: const TextStyle(color: Color(0xFF454343), fontSize: 15, fontFamily: 'Inter', fontWeight: FontWeight.w400),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // ✨ UPDATED: Made the filter icon tappable
                  GestureDetector(
                    onTap: _showFilterDialog,
                    child: const FilterIcon(),
                  ),
                ],
              ),
              // ✨ ADDED: A "Clear Filter" button that only appears when a filter is active
              if (isFilterActive)
                Padding(
                  padding: const EdgeInsets.only(top: 12.0),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: ActionChip(
                      avatar: const Icon(Icons.clear, size: 16),
                      label: const Text('Clear Filters'),
                      onPressed: _clearFilters,
                    ),
                  ),
                ),
              const SizedBox(height: 24),
              Expanded(
                child: Container(
                  decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.all(Radius.circular(15))),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.fromLTRB(16, 20, 16, 10),
                        child: HistoryTitle(),
                      ),
                      Expanded(
                        child: _isLoading
                            ? const Center(child: CircularProgressIndicator())
                            : _filteredTransactions.isEmpty
                                ? const Center(child: Text("No transaction records found.", style: TextStyle(fontSize: 16, color: Colors.grey)))
                                : ListView.builder(
                                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                    itemCount: _filteredTransactions.length,
                                    itemBuilder: (context, index) {
                                      final transaction = _filteredTransactions[index];
                                      return Padding(
                                        padding: const EdgeInsets.only(bottom: 12.0),
                                        child: HistoryCard(
                                          transaction: transaction,
                                          onDelete: () => _deleteTransaction(transaction),
                                        ),
                                      );
                                    },
                                  ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

// --- Reusable Widgets (Unchanged) ---
class HistoryCard extends StatelessWidget {
  final Transaction transaction;
  final VoidCallback onDelete;
  const HistoryCard({super.key, required this.transaction, required this.onDelete});
  void _confirmDelete(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Are you sure?'),
        content: const Text('Do you want to permanently delete this transaction?'),
        actions: <Widget>[
          TextButton(child: const Text('No'), onPressed: () => Navigator.of(ctx).pop()),
          TextButton(
            child: const Text('Yes', style: TextStyle(color: Colors.red)),
            onPressed: () {
              onDelete();
              Navigator.of(ctx).pop();
            },
          ),
        ],
      ),
    );
  }
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.pushNamed(context, '/transaction_details', arguments: transaction);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: ShapeDecoration(
          color: const Color(0xFFFDF9F6),
          shape: RoundedRectangleBorder(side: const BorderSide(width: 1, color: Color(0xFFDB944B)), borderRadius: BorderRadius.circular(8)),
          shadows: const [BoxShadow(color: Color(0x3F000000), blurRadius: 2, offset: Offset(0, 1))],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(transaction.customerName, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87)),
                  const SizedBox(height: 4),
                  Text(transaction.grainType, style: const TextStyle(fontSize: 14, color: Colors.black54)),
                  const SizedBox(height: 8),
                  Text(DateFormat('dd MMM yyyy, hh:mm a').format(transaction.date), style: const TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
            ),
            Text('₹${transaction.totalAmount.toStringAsFixed(2)}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFFDB944B))),
            IconButton(
              icon: const Icon(Icons.delete, color: Colors.red),
              onPressed: () => _confirmDelete(context),
              tooltip: 'Delete Transaction',
            ),
          ],
        ),
      ),
    );
  }
}

class UserIcon extends StatelessWidget {
  const UserIcon({super.key});
  @override
  Widget build(BuildContext context) {
    return Consumer<ProfileProvider>(
      builder: (context, profileProvider, child) {
        return GestureDetector(
          onTap: () => Navigator.pushNamed(context, '/info', arguments: 'history'),
          child: Container(
            width: 52,
            height: 52,
            decoration: ShapeDecoration(
              image: DecorationImage(
                image: profileProvider.userImage,
                fit: BoxFit.cover,
              ),
              shape: RoundedRectangleBorder(
                side: const BorderSide(width: 1, color: Color(0xFFDB944B)),
                borderRadius: BorderRadius.circular(26),
              ),
            ),
          ),
        );
      },
    );
  }
}

class FilterIcon extends StatelessWidget {
  const FilterIcon({super.key});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15)),
      child: Center(child: Image.asset("lib/assets/filter.png", width: 26, height: 26)),
    );
  }
}

class HistoryTitle extends StatelessWidget {
  const HistoryTitle({super.key});
  @override
  Widget build(BuildContext context) {
    return const Text(
      'History',
      style: TextStyle(color: Color(0xFFDB944B), fontSize: 15, fontFamily: 'Inter', fontWeight: FontWeight.w700, decoration: TextDecoration.underline, decorationColor: Color(0xFFDB944B)),
    );
  }
}

class BackArrow extends StatelessWidget {
  const BackArrow({super.key});
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.pop(context),
      child: Container(
        width: 40,
        height: 40,
        decoration: const BoxDecoration(image: DecorationImage(image: AssetImage("lib/assets/back_arrow.png"), fit: BoxFit.contain)),
      ),
    );
  }
}

// ✨ ADDED: A new, functional dialog widget for filtering by date
class FilterDialog extends StatefulWidget {
  final DateTime? initialFromDate;
  final DateTime? initialToDate;

  const FilterDialog({super.key, this.initialFromDate, this.initialToDate});

  @override
  State<FilterDialog> createState() => _FilterDialogState();
}

class _FilterDialogState extends State<FilterDialog> {
  DateTime? _fromDate;
  DateTime? _toDate;

  late final TextEditingController _fromController;
  late final TextEditingController _toController;

  @override
  void initState() {
    super.initState();
    _fromDate = widget.initialFromDate;
    _toDate = widget.initialToDate;

    _fromController = TextEditingController(
      text: _fromDate != null ? DateFormat('dd/MM/yyyy').format(_fromDate!) : '',
    );
    _toController = TextEditingController(
      text: _toDate != null ? DateFormat('dd/MM/yyyy').format(_toDate!) : '',
    );
  }
  
  @override
  void dispose() {
    _fromController.dispose();
    _toController.dispose();
    super.dispose();
  }

  Future<void> _pickDate(bool isFromDate) async {
    final now = DateTime.now();
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: (isFromDate ? _fromDate : _toDate) ?? now,
      firstDate: DateTime(2000),
      lastDate: now,
    );

    if (pickedDate != null) {
      setState(() {
        if (isFromDate) {
          _fromDate = pickedDate;
          _fromController.text = DateFormat('dd/MM/yyyy').format(pickedDate);
        } else {
          _toDate = pickedDate;
          _toController.text = DateFormat('dd/MM/yyyy').format(pickedDate);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFFF2E4DA),
          borderRadius: BorderRadius.circular(25),
          border: Border.all(width: 2, color: Colors.black),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Filter',
                  style: TextStyle(
                    color: Color(0xFFDB944B),
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    decoration: TextDecoration.underline,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // From Date
            const Text('From Date', style: TextStyle(color: Color(0xFFDB944B), fontSize: 15, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            TextField(
              controller: _fromController,
              readOnly: true,
              onTap: () => _pickDate(true),
              decoration: InputDecoration(
                hintText: 'Select date',
                filled: true,
                fillColor: const Color(0xFFFCFCFC),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: Color(0xFFDB944B)),
                ),
                suffixIcon: const Icon(Icons.calendar_today),
              ),
            ),
            const SizedBox(height: 16),

            // To Date
            const Text('Till Date', style: TextStyle(color: Color(0xFFDB944B), fontSize: 15, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            TextField(
              controller: _toController,
              readOnly: true,
              onTap: () => _pickDate(false),
              decoration: InputDecoration(
                hintText: 'Select date',
                filled: true,
                fillColor: const Color(0xFFFCFCFC),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: Color(0xFFDB944B)),
                ),
                suffixIcon: const Icon(Icons.calendar_today),
              ),
            ),
            const SizedBox(height: 24),

            // OK Button
            SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFDB944B),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                onPressed: () {
                  Navigator.of(context).pop({'from': _fromDate, 'to': _toDate});
                },
                child: const Text(
                  'OK',
                  style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w500),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
