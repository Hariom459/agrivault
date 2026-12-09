import 'package:agrivault/providers/profile_provider.dart';
import 'package:agrivault/services/backup_service.dart';
import 'package:agrivault/utils/app_constants.dart';
import 'package:agrivault/utils/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';

class BackupPage extends StatefulWidget {
  const BackupPage({super.key});

  @override
  State<BackupPage> createState() => _BackupPageState();
}

class _BackupPageState extends State<BackupPage> {
  final _backupService = BackupService();
  bool _isLoading = true;
  bool _isActionRunning = false;
  
  Map<String, dynamic>? _cloudMetadata;
  String? _metadataError;

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _metadataError = null;
    });

    try {
      final meta = await _backupService.getCloudBackupMetadata();
      if (!mounted) return;
      setState(() {
        _cloudMetadata = meta;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _metadataError = e.toString().contains('No backup found') 
            ? 'No cloud backup exists yet.' 
            : 'Cloud backup is corrupted or invalid.';
        _cloudMetadata = null;
        _isLoading = false;
      });
    }
  }

  Future<void> _onBackupNow() async {
    setState(() => _isActionRunning = true);
    try {
      await _backupService.uploadToCloud();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Backup successful!', style: GoogleFonts.inter()),
            backgroundColor: kSuccessGreen,
          ),
        );
      }
      await _loadDashboardData();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Backup failed: $e', style: GoogleFonts.inter()),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isActionRunning = false);
    }
  }

  Future<void> _onRestoreBackup() async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Restore Backup', style: GoogleFonts.inter(fontWeight: FontWeight.bold)),
        content: Text(
          'This will completely replace all local data with the cloud backup. '
          'Are you sure you want to proceed?',
          style: GoogleFonts.inter(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text('Cancel', style: TextStyle(color: kPrimary)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Restore', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isActionRunning = true);

    try {
      await _backupService.restoreFromCloud();
      if (mounted) {
        await context.read<ProfileProvider>().loadProfile();
        await _loadDashboardData();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Restore successful!', style: GoogleFonts.inter()),
            backgroundColor: kSuccessGreen,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        _handleRestoreFailure(e.toString());
      }
    } finally {
      if (mounted) setState(() => _isActionRunning = false);
    }
  }

  Future<void> _handleRestoreFailure(String errorMsg) async {
    final hasEmergency = await _backupService.hasEmergencyBackup();
    
    if (!mounted) return;

    if (hasEmergency) {
      final bool? recover = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => AlertDialog(
          title: Text('Restore Failed', style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: Colors.red)),
          content: Text(
            'The cloud restore failed: $errorMsg\n\n'
            'Your previous local data is available in an emergency backup.',
            style: GoogleFonts.inter(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text('Cancel', style: TextStyle(color: kPrimary)),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: ElevatedButton.styleFrom(backgroundColor: kSuccessGreen),
              child: const Text('Recover Previous Data', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      );

      if (recover == true) {
        try {
          await _backupService.recoverFromEmergencyBackup();
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Emergency recovery successful.'), backgroundColor: kSuccessGreen),
            );
          }
        } catch (recoverErr) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Emergency recovery failed: $recoverErr'), backgroundColor: Colors.red),
            );
          }
        }
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Restore failed: $errorMsg'), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = AppStrings.of(context);
    final user = FirebaseAuth.instance.currentUser;
    final bool canRestore = _cloudMetadata != null && !_isActionRunning;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(strings.backupRestore,
            style: GoogleFonts.inter(fontWeight: FontWeight.w700)),
        centerTitle: true,
      ),
      body: user == null
          ? Center(
              child: Text(strings.isHindi
                  ? 'क्लाउड बैकअप के लिए कृपया लॉगिन करें।'
                  : 'Please log in to use Cloud Backup.'))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildDashboardCard(strings),
                  const SizedBox(height: 24),
                  
                  if (_isActionRunning)
                    const Center(child: CircularProgressIndicator(color: kPrimary))
                  else ...[
                    // ── Backup Now button ──────────────────────────────
                    SizedBox(
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: _onBackupNow,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: kPrimary,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        icon: const Icon(Icons.backup_outlined, color: Colors.white),
                        label: Text(strings.backupNowBtn,
                            style: GoogleFonts.inter(
                                color: Colors.white, fontWeight: FontWeight.bold)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    // ── Restore button ─────────────────────────────────
                    SizedBox(
                      height: 50,
                      child: OutlinedButton.icon(
                        onPressed: canRestore ? _onRestoreBackup : null,
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: canRestore ? kPrimary : Colors.grey),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        icon: Icon(Icons.restore, color: canRestore ? kPrimary : Colors.grey),
                        label: Text(strings.restoreBackupBtn,
                            style: GoogleFonts.inter(
                                color: canRestore ? kPrimary : Colors.grey,
                                fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _buildDashboardCard(AppStrings strings) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kPrimary.withValues(alpha: 0.2)),
        boxShadow: [kShadowSm],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.cloud_done, color: kPrimary),
              const SizedBox(width: 8),
              Text(
                  strings.isHindi
                      ? 'क्लाउड बैकअप स्थिति'
                      : 'Cloud Backup Status',
                  style: GoogleFonts.inter(
                      fontSize: 16, fontWeight: FontWeight.bold)),
            ],
          ),
          const Divider(height: 30),
          if (_isLoading)
            const Center(child: CircularProgressIndicator(color: kPrimary))
          else if (_metadataError != null)
            Text(_metadataError!, style: GoogleFonts.inter(color: Colors.red, fontWeight: FontWeight.w500))
          else if (_cloudMetadata != null) ...[
            _buildMetaRow(strings.isHindi ? 'अंतिम बैकअप' : 'Last Backup',
                DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.parse(_cloudMetadata!['backupTimestamp']))),
            _buildMetaRow(strings.isHindi ? 'आकार' : 'Backup Size',
                '${(_cloudMetadata!['sizeBytes'] / 1024).toStringAsFixed(1)} KB'),
            _buildMetaRow(strings.entries, '${_cloudMetadata!['transactionCount']}'),
            _buildMetaRow(strings.partiesCountLabel, '${_cloudMetadata!['partyCount']}'),
            _buildMetaRow(strings.isHindi ? 'स्कीमा संस्करण' : 'Schema Version',
                'v${_cloudMetadata!['schemaVersion']}'),
          ]
        ],
      ),
    );
  }

  Widget _buildMetaRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: GoogleFonts.inter(color: Colors.grey[600])),
          Text(value, style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
