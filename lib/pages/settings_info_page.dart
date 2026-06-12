import 'package:agrivault/utils/app_constants.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

enum SettingsInfoKind {
  about,
  terms,
  tech,
}

class SettingsInfoPage extends StatefulWidget {
  final SettingsInfoKind kind;

  const SettingsInfoPage({super.key, required this.kind});

  @override
  State<SettingsInfoPage> createState() => _SettingsInfoPageState();
}

class _SettingsInfoPageState extends State<SettingsInfoPage> {
  bool _entranceComplete = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _entranceComplete = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          _title,
          style: GoogleFonts.inter(
            color: theme.colorScheme.onSurface,
            fontWeight: FontWeight.w700,
          ),
        ),
        iconTheme: IconThemeData(color: theme.colorScheme.onSurface),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: AnimatedSlide(
          offset: _entranceComplete ? Offset.zero : const Offset(0, 0.04),
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOut,
          child: AnimatedOpacity(
            opacity: _entranceComplete ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeOut,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: theme.cardColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: theme.brightness == Brightness.dark
                      ? Colors.white.withValues(alpha: 0.07)
                      : kPrimary.withValues(alpha: 0.18),
                ),
                boxShadow: theme.brightness == Brightness.dark
                    ? []
                    : const [
                        BoxShadow(
                          color: Color(0x0D000000),
                          blurRadius: 4,
                          offset: Offset(0, 2),
                        ),
                      ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(_icon, size: 32, color: kPrimary),
                  const SizedBox(height: 14),
                  Text(
                    _title,
                    style: GoogleFonts.inter(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    _body,
                    style: GoogleFonts.inter(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                      fontSize: 14.5,
                      height: 1.55,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  IconData get _icon {
    switch (widget.kind) {
      case SettingsInfoKind.about:
        return Icons.info_outline_rounded;
      case SettingsInfoKind.terms:
        return Icons.privacy_tip_outlined;
      case SettingsInfoKind.tech:
        return Icons.code_rounded;
    }
  }

  String get _title {
    switch (widget.kind) {
      case SettingsInfoKind.about:
        return 'About AgriVault';
      case SettingsInfoKind.terms:
        return 'Terms & Privacy';
      case SettingsInfoKind.tech:
        return 'Technology Used';
    }
  }

  String get _body {
    switch (widget.kind) {
      case SettingsInfoKind.about:
        return 'AgriVault is built for wholesale grain work and farmer service jobs. It helps record grain buying, grain selling, cleaning, sorting, packing, labour, bags, medicine charges, and person-wise transaction history.';
      case SettingsInfoKind.terms:
        return 'This app stores business records on the device database. Users should enter correct transaction details, review amounts before saving, and keep their device secure. Future versions should add encrypted local storage, backup, restore, and a full legal privacy policy before public release.';
      case SettingsInfoKind.tech:
        return 'Flutter, Dart, SQLite via sqflite, Firebase Authentication, Google Sign-In, Provider, fl_chart, image_picker, share_plus, path_provider, permission_handler, and settings_ui.';
    }
  }
}
