import 'package:agrivault/models/transaction_model.dart';
import 'package:agrivault/services/export_service.dart';
import 'package:agrivault/utils/app_constants.dart';
import 'package:agrivault/utils/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

/// Transaction export screen with live filter preview, PDF & Excel generation.
class ExportPage extends StatefulWidget {
  const ExportPage({super.key});

  @override
  State<ExportPage> createState() => _ExportPageState();
}

class _ExportPageState extends State<ExportPage> {
  final _exportService = ExportService();

  // ── Filter state ───────────────────────────────────────────────
  _TimePreset _selectedPreset = _TimePreset.all;
  DateTime? _customFrom;
  DateTime? _customTo;

  PaymentStatus? _filterPaymentStatus;
  String? _filterGrainType;
  String? _filterPaymentMethod;

  // ── Preview & export state ─────────────────────────────────────
  int _previewCount = 0;
  bool _isCountLoading = false;
  bool _isExporting = false;

  static const List<String> _grainTypes = [
    'All Grains',
    'Wheat (गेहूँ)',
    'Toor Dal (तुअर दाल)',
    'Sorghum (ज्वार)',
    'Chickpeas (चना)',
    'Pearl Millet (बाजरा)',
    'Maize (मक्का)',
    'Soybean (सोयाबीन)',
  ];

  static const List<String> _paymentMethods = [
    'All Methods',
    'Cash',
    'Cheque',
    'Online',
    'Credit',
  ];

  @override
  void initState() {
    super.initState();
    _refreshPreviewCount();
  }

  ExportFilter get _currentFilter {
    final range = _selectedPreset.dateRange(_customFrom, _customTo);
    return ExportFilter(
      fromDate: range.$1,
      toDate: range.$2,
      grainType:
          (_filterGrainType == null || _filterGrainType == 'All Grains')
              ? null
              : _filterGrainType,
      paymentMethod: (_filterPaymentMethod == null ||
              _filterPaymentMethod == 'All Methods')
          ? null
          : _filterPaymentMethod,
      paymentStatus: _filterPaymentStatus,
    );
  }

  Future<void> _refreshPreviewCount() async {
    setState(() => _isCountLoading = true);
    final results =
        await _exportService.getFilteredTransactions(_currentFilter);
    if (mounted) {
      setState(() {
        _previewCount = results.length;
        _isCountLoading = false;
      });
    }
  }

  Future<void> _pickCustomDate(bool isFrom) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: (isFrom ? _customFrom : _customTo) ?? now,
      firstDate: DateTime(2000),
      lastDate: now,
    );
    if (picked != null && mounted) {
      setState(() {
        if (isFrom) {
          _customFrom = picked;
        } else {
          _customTo = picked;
        }
        _selectedPreset = _TimePreset.custom;
      });
      _refreshPreviewCount();
    }
  }

  Future<void> _onExport(String format) async {
    if (_isExporting) return;
    setState(() => _isExporting = true);
    try {
      final file = format == 'PDF'
          ? await _exportService.exportToPdf(_currentFilter)
          : await _exportService.exportToExcel(_currentFilter);
      if (!mounted) return;
      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'AgriVault $format Report ($_previewCount transactions)',
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Export failed: $e',
            style: GoogleFonts.inter(fontSize: 13),
          ),
          backgroundColor: kDangerRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final strings = AppStrings.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          strings.exportData,
          style: GoogleFonts.inter(
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.onSurface),
        ),
        centerTitle: true,
        iconTheme: IconThemeData(color: theme.colorScheme.onSurface),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Live preview banner ────────────────────────────
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [kPrimary, kPrimaryDeep],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [kShadowLg],
              ),
              child: Row(
                children: [
                  const Icon(Icons.filter_list_rounded,
                      color: Colors.white, size: 24),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isCountLoading
                              ? (strings.isHindi ? 'गिनती हो रही है...' : 'Counting...')
                              : strings.entriesCount(_previewCount),
                          style: GoogleFonts.inter(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5,
                          ),
                        ),
                        Text(
                          strings.isHindi
                              ? 'वर्तमान फ़िल्टर से मेल खाते हैं'
                              : 'match your current filters',
                          style: GoogleFonts.inter(
                            color: Colors.white.withValues(alpha: 0.75),
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_isCountLoading)
                    const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 22),

            // ── Time filter ────────────────────────────────────
            _SectionLabel(strings.timePeriodLabel),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _TimePreset.values.map((preset) {
                final selected = _selectedPreset == preset;
                return GestureDetector(
                  onTap: () {
                    setState(() => _selectedPreset = preset);
                    if (preset != _TimePreset.custom) _refreshPreviewCount();
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: selected ? kPrimary : theme.cardColor,
                      border: Border.all(
                        color: selected
                            ? kPrimary
                            : kPrimary.withValues(alpha: 0.22),
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: isDark ? [] : [kShadowSm],
                    ),
                    child: Text(
                      preset.localizedLabel(strings.isHindi),
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: selected
                            ? Colors.white
                            : theme.colorScheme.onSurface
                                .withValues(alpha: 0.65),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),

            // Custom date pickers
            if (_selectedPreset == _TimePreset.custom) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _DatePickerField(
                      label: strings.from,
                      date: _customFrom,
                      onTap: () => _pickCustomDate(true),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _DatePickerField(
                      label: strings.to,
                      date: _customTo,
                      onTap: () => _pickCustomDate(false),
                    ),
                  ),
                ],
              ),
            ],

            const SizedBox(height: 22),

            // ── Payment status filter ──────────────────────────
            _SectionLabel(strings.paymentStatusSectionLabel),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _StatusChip(
                  label: strings.all,
                  selected: _filterPaymentStatus == null,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                  onTap: () {
                    setState(() => _filterPaymentStatus = null);
                    _refreshPreviewCount();
                  },
                ),
                _StatusChip(
                  label: '✓ ${strings.paymentStatusLabel(PaymentStatus.paid)}',
                  selected: _filterPaymentStatus == PaymentStatus.paid,
                  color: kSuccessGreen,
                  onTap: () {
                    setState(() => _filterPaymentStatus = PaymentStatus.paid);
                    _refreshPreviewCount();
                  },
                ),
                _StatusChip(
                  label:
                      '⏳ ${strings.paymentStatusLabel(PaymentStatus.pending)}',
                  selected: _filterPaymentStatus == PaymentStatus.pending,
                  color: const Color(0xFFF59E0B),
                  onTap: () {
                    setState(
                        () => _filterPaymentStatus = PaymentStatus.pending);
                    _refreshPreviewCount();
                  },
                ),
                _StatusChip(
                  label:
                      '◑ ${strings.paymentStatusLabel(PaymentStatus.partiallyPaid)}',
                  selected:
                      _filterPaymentStatus == PaymentStatus.partiallyPaid,
                  color: const Color(0xFFE65100),
                  onTap: () {
                    setState(() =>
                        _filterPaymentStatus = PaymentStatus.partiallyPaid);
                    _refreshPreviewCount();
                  },
                ),
              ],
            ),

            const SizedBox(height: 22),

            // ── Grain type filter ──────────────────────────────
            _SectionLabel(strings.grainTypeSectionLabel),
            const SizedBox(height: 10),
            _DropdownFilter(
              value: _filterGrainType ?? 'All Grains',
              items: _grainTypes,
              onChanged: (v) {
                setState(() => _filterGrainType = v);
                _refreshPreviewCount();
              },
            ),

            const SizedBox(height: 16),

            // ── Payment method filter ──────────────────────────
            _SectionLabel(strings.paymentMethodSectionLabel),
            const SizedBox(height: 10),
            _DropdownFilter(
              value: _filterPaymentMethod ?? 'All Methods',
              items: _paymentMethods,
              onChanged: (v) {
                setState(() => _filterPaymentMethod = v);
                _refreshPreviewCount();
              },
            ),

            const SizedBox(height: 28),

            // ── Export buttons ─────────────────────────────────
            _SectionLabel(strings.isHindi ? 'एक्सपोर्ट फ़ॉर्मेट' : 'EXPORT FORMAT'),
            const SizedBox(height: 12),
            if (_isExporting)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(
                  child: CircularProgressIndicator(color: kPrimary),
                ),
              )
            else
              Row(
                children: [
                  Expanded(
                    child: _ExportButton(
                      label: strings.exportPdfBtn,
                      icon: Icons.picture_as_pdf_outlined,
                      color: kDangerRed,
                      onTap: () => _onExport('PDF'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _ExportButton(
                      label: strings.exportExcelBtn,
                      icon: Icons.table_chart_outlined,
                      color: kSuccessGreen,
                      onTap: () => _onExport('Excel'),
                    ),
                  ),
                ],
              ),

            const SizedBox(height: 16),

            // ── Export info note ───────────────────────────────
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: kPrimary.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: kPrimary.withValues(alpha: 0.15)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline_rounded,
                      color: kPrimary, size: 18),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Generates a formatted PDF report or 3-sheet Excel (.xlsx) workbook with Summary, Transactions, and Payment Ledger.',
                      style: GoogleFonts.inter(
                        fontSize: 12.5,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.60),
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Time preset enum ──────────────────────────────────────────────
enum _TimePreset {
  all,
  today,
  week,
  month,
  year,
  custom;

  String localizedLabel(bool isHindi) {
    if (!isHindi) return label;
    switch (this) {
      case _TimePreset.all:
        return 'सभी समय';
      case _TimePreset.today:
        return 'आज';
      case _TimePreset.week:
        return 'इस सप्ताह';
      case _TimePreset.month:
        return 'इस महीने';
      case _TimePreset.year:
        return 'इस वर्ष';
      case _TimePreset.custom:
        return 'कस्टम';
    }
  }

  String get label {
    switch (this) {
      case _TimePreset.all:
        return 'All Time';
      case _TimePreset.today:
        return 'Today';
      case _TimePreset.week:
        return 'This Week';
      case _TimePreset.month:
        return 'This Month';
      case _TimePreset.year:
        return 'This Year';
      case _TimePreset.custom:
        return 'Custom';
    }
  }

  (DateTime?, DateTime?) dateRange(
      DateTime? customFrom, DateTime? customTo) {
    final now = DateTime.now();
    switch (this) {
      case _TimePreset.all:
        return (null, null);
      case _TimePreset.today:
        return (DateTime(now.year, now.month, now.day), now);
      case _TimePreset.week:
        return (now.subtract(const Duration(days: 7)), now);
      case _TimePreset.month:
        return (DateTime(now.year, now.month, 1), now);
      case _TimePreset.year:
        return (DateTime(now.year, 1, 1), now);
      case _TimePreset.custom:
        return (customFrom, customTo);
    }
  }
}

// ── Reusable filter widgets ───────────────────────────────────────
class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: GoogleFonts.inter(
        color: kPrimary,
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.8,
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _StatusChip({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.12) : Colors.transparent,
          border: Border.all(
              color: selected ? color : color.withValues(alpha: 0.30)),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: selected
                ? color
                : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.55),
          ),
        ),
      ),
    );
  }
}

class _DropdownFilter extends StatelessWidget {
  final String value;
  final List<String> items;
  final ValueChanged<String?> onChanged;

  const _DropdownFilter({
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: theme.cardColor,
        border: Border.all(color: kPrimary.withValues(alpha: 0.22)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: DropdownButton<String>(
        value: value,
        isExpanded: true,
        underline: const SizedBox.shrink(),
        dropdownColor: theme.cardColor,
        style: GoogleFonts.inter(
            color: theme.colorScheme.onSurface, fontSize: 14),
        items: items
            .map((g) => DropdownMenuItem(value: g, child: Text(g)))
            .toList(),
        onChanged: onChanged,
      ),
    );
  }
}

class _DatePickerField extends StatelessWidget {
  final String label;
  final DateTime? date;
  final VoidCallback onTap;

  const _DatePickerField({
    required this.label,
    required this.date,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: theme.cardColor,
          border: Border.all(color: kPrimary.withValues(alpha: 0.22)),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            const Icon(Icons.calendar_today_rounded,
                color: kPrimary, size: 16),
            const SizedBox(width: 8),
            Text(
              date != null
                  ? DateFormat('dd MMM yy').format(date!)
                  : label,
              style: GoogleFonts.inter(
                color: date != null
                    ? theme.colorScheme.onSurface
                    : theme.colorScheme.onSurface.withValues(alpha: 0.40),
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExportButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ExportButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          border: Border.all(color: color.withValues(alpha: 0.30)),
          borderRadius: BorderRadius.circular(13),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 6),
            Text(
              label,
              style: GoogleFonts.inter(
                color: color,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 3),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'Ready to Share',
                style: GoogleFonts.inter(
                  color: color,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
