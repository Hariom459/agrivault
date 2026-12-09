import 'dart:io';
import 'package:agrivault/providers/profile_provider.dart';
import 'package:agrivault/services/auth_service.dart';
import 'package:agrivault/services/database_helper.dart';
import 'package:agrivault/utils/app_constants.dart';
import 'package:agrivault/utils/app_strings.dart';
import 'package:agrivault/widgets/app_back_button.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';
import 'package:permission_handler/permission_handler.dart';

class InfoPage extends StatefulWidget {
  final String fromPage;

  const InfoPage({super.key, required this.fromPage});

  @override
  State<InfoPage> createState() => _InfoPageState();
}

class _InfoPageState extends State<InfoPage> {
  final AuthService _authService = AuthService();
  final DatabaseHelper _dbHelper = DatabaseHelper();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _companyController;

  File? _newProfileImageFile;
  String? _savedImagePath;
  bool _isSaving = false;
  bool _entranceComplete = false;

  @override
  void initState() {
    super.initState();
    final user = _authService.currentUser;
    _nameController = TextEditingController(text: user?.displayName ?? '');
    _emailController = TextEditingController(text: user?.email ?? 'No email');
    _companyController = TextEditingController();
    _loadUserInfo();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _entranceComplete = true);
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _companyController.dispose();
    super.dispose();
  }

  // ── Data ────────────────────────────────────────

  Future<void> _loadUserInfo() async {
    final userEmail = _authService.currentUser?.email;
    if (userEmail != null) {
      final userData = await _dbHelper.getUserByEmail(userEmail);
      if (mounted && userData != null) {
        setState(() {
          _companyController.text = userData['companyName'] ?? '';
          _savedImagePath = userData['profileImagePath'];
        });
      }
    }
  }

  Future<void> _saveUserInfo() async {
    final userEmail = _authService.currentUser?.email;
    if (userEmail == null) return;

    setState(() => _isSaving = true);

    try {
      await _authService.updateDisplayName(_nameController.text.trim());
      await _dbHelper.updateUserCompany(
          userEmail, _companyController.text.trim());

      if (_newProfileImageFile != null) {
        await _dbHelper.updateUserProfileImage(
            userEmail, _newProfileImageFile!.path);
      }

      if (mounted) {
        Provider.of<ProfileProvider>(context, listen: false).loadProfile();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile saved successfully!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  // ── Image Picking ─────────────────────────────────

  Future<void> _pickImageWithPermission(ImageSource source) async {
    if (source == ImageSource.gallery) {
      // On Android 13+ the system image picker manages its own permissions.
      // Attempt to open the picker directly; if it returns null the user
      // denied access inside the picker — no crash, just no image.
      await _pickImage(source);
      return;
    }

    // Camera always requires an explicit permission grant.
    final status = await Permission.camera.request();

    if (status.isGranted) {
      await _pickImage(source);
    } else if (status.isPermanentlyDenied) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text(
                  'Camera permission is required. Please enable it in app settings.')),
        );
        openAppSettings();
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Camera permission was denied.')),
        );
      }
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    final ImagePicker picker = ImagePicker();
    final XFile? image =
        await picker.pickImage(source: source, imageQuality: 80);

    if (image != null) {
      final directory = await getApplicationDocumentsDirectory();
      final String fileName = p.basename(image.path);
      final File savedImage =
          await File(image.path).copy('${directory.path}/$fileName');

      setState(() {
        _newProfileImageFile = savedImage;
      });
    }
  }

  void _showImagePickerSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Text(
                'Change profile photo',
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: _ImageSourceOption(
                      icon: Icons.camera_alt_rounded,
                      label: 'Camera',
                      onTap: () {
                        Navigator.of(context).pop();
                        _pickImageWithPermission(ImageSource.camera);
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _ImageSourceOption(
                      icon: Icons.photo_library_rounded,
                      label: 'Gallery',
                      onTap: () {
                        Navigator.of(context).pop();
                        _pickImageWithPermission(ImageSource.gallery);
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Build ─────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = AppStrings.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            // Top bar
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12),
              child: Row(
                children: [
                  const AppBackButton(),
                  const Spacer(),
                  Text(
                    strings.isHindi ? 'प्रोफ़ाइल' : 'Profile',
                    style: GoogleFonts.inter(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const Spacer(),
                  const SizedBox(width: 40), // balance the back button
                ],
              ),
            ),
            // Scrollable content
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 22.0),
                children: [
                  const SizedBox(height: 12),
                  AnimatedScale(
                    scale: _entranceComplete ? 1.0 : 0.9,
                    duration: const Duration(milliseconds: 400),
                    curve: Curves.easeOut,
                    child: AnimatedOpacity(
                      opacity: _entranceComplete ? 1.0 : 0.0,
                      duration: const Duration(milliseconds: 400),
                      curve: Curves.easeOut,
                      child: _buildProfileImage(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  AnimatedOpacity(
                    opacity: _entranceComplete ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 400),
                    curve: Curves.easeOut,
                    child: Center(
                      child: GestureDetector(
                        onTap: _showImagePickerSheet,
                        child: Text(
                          strings.isHindi ? 'फ़ोटो बदलें' : 'Change photo',
                          style: GoogleFonts.inter(
                            color: kPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  AnimatedSlide(
                    offset: _entranceComplete ? Offset.zero : const Offset(0, 0.05),
                    duration: const Duration(milliseconds: 500),
                    curve: Curves.easeOut,
                    child: AnimatedOpacity(
                      opacity: _entranceComplete ? 1.0 : 0.0,
                      duration: const Duration(milliseconds: 500),
                      curve: Curves.easeOut,
                      child: _buildInfoCard(),
                    ),
                  ),
                  const SizedBox(height: 28),
                  AnimatedSlide(
                    offset: _entranceComplete ? Offset.zero : const Offset(0, 0.06),
                    duration: const Duration(milliseconds: 600),
                    curve: Curves.easeOut,
                    child: AnimatedOpacity(
                      opacity: _entranceComplete ? 1.0 : 0.0,
                      duration: const Duration(milliseconds: 600),
                      curve: Curves.easeOut,
                      child: _buildActionButtons(),
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileImage() {
    final googlePhotoUrl = _authService.currentUser?.photoURL;
    ImageProvider imageProvider;

    if (_newProfileImageFile != null && _newProfileImageFile!.existsSync()) {
      imageProvider = FileImage(_newProfileImageFile!);
    } else if (_savedImagePath != null &&
        _savedImagePath!.isNotEmpty &&
        File(_savedImagePath!).existsSync()) {
      imageProvider = FileImage(File(_savedImagePath!));
    } else if (googlePhotoUrl != null) {
      imageProvider = NetworkImage(googlePhotoUrl);
    } else {
      imageProvider = const AssetImage('lib/assets/user_icon.png');
    }

    return GestureDetector(
      onTap: _showImagePickerSheet,
      child: Center(
        child: Stack(
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: kPrimary, width: 2.5),
                image: DecorationImage(
                  image: imageProvider,
                  fit: BoxFit.cover,
                ),
              ),
            ),
            Positioned(
              bottom: 0,
              right: 0,
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: kPrimary,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    width: 2.5,
                  ),
                ),
                child: const Icon(
                  Icons.camera_alt_rounded,
                  size: 15,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final strings = AppStrings.of(context);
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.07)
              : kPrimary.withValues(alpha: 0.18),
        ),
        boxShadow: isDark ? [] : [kShadowSm],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildLabel(strings.isHindi ? 'नाम' : 'Name'),
          const SizedBox(height: 8),
          _buildInputField(
              _nameController, strings.isHindi ? 'अपना नाम दर्ज करें' : 'Enter your name'),
          const SizedBox(height: 20),
          _buildLabel(strings.isHindi ? 'कंपनी / दुकान का नाम' : 'Company Name'),
          const SizedBox(height: 8),
          _buildInputField(_companyController,
              strings.isHindi ? 'कंपनी का नाम दर्ज करें' : 'Enter company name'),
          const SizedBox(height: 20),
          _buildLabel(strings.isHindi ? 'ईमेल' : 'Email'),
          const SizedBox(height: 8),
          _buildInputField(
              _emailController,
              strings.isHindi ? 'ईमेल पता' : 'Email address',
              readOnly: true),
        ],
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: GoogleFonts.inter(
        color: kPrimary,
        fontSize: 13.5,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Widget _buildInputField(TextEditingController controller, String hint,
      {bool readOnly = false}) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.10)
        : kPrimary.withValues(alpha: 0.22);
    final borderRadius = BorderRadius.circular(12);
    return TextField(
      controller: controller,
      readOnly: readOnly,
      style: GoogleFonts.inter(
        fontSize: 15,
        color: readOnly
            ? theme.colorScheme.onSurface.withValues(alpha: 0.5)
            : theme.colorScheme.onSurface,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.inter(
          color: theme.colorScheme.onSurface.withValues(alpha: 0.35),
          fontSize: 14.5,
        ),
        filled: true,
        fillColor: readOnly
            ? theme.colorScheme.onSurface.withValues(alpha: 0.06)
            : theme.cardColor,
        isDense: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        enabledBorder: OutlineInputBorder(
          borderRadius: borderRadius,
          borderSide: BorderSide(color: borderColor, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: borderRadius,
          borderSide: BorderSide(
            color: kPrimary.withValues(alpha: 0.55),
            width: 1.5,
          ),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: borderRadius,
          borderSide: BorderSide(color: borderColor, width: 1),
        ),
        border: OutlineInputBorder(
          borderRadius: borderRadius,
          borderSide: BorderSide(color: borderColor, width: 1),
        ),
      ),
    );
  }

  Widget _buildActionButtons() {
    final strings = AppStrings.of(context);
    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 50,
            child: OutlinedButton.icon(
              onPressed: () async {
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: Text(strings.signOutTitle),
                    content: Text(strings.signOutMessage),
                    actions: [
                      TextButton(
                        child: Text(strings.cancel),
                        onPressed: () => Navigator.of(ctx).pop(false),
                      ),
                      TextButton(
                        child: Text(strings.signOut,
                            style: GoogleFonts.inter(color: Colors.redAccent)),
                        onPressed: () => Navigator.of(ctx).pop(true),
                      ),
                    ],
                  ),
                );
                if (confirmed == true) {
                  await _authService.signOut();
                  if (mounted) {
                    Navigator.pushNamedAndRemoveUntil(
                        context, '/', (route) => false);
                  }
                }
              },
              icon: const Icon(Icons.logout_rounded, size: 18),
              label: Text(
                strings.signOut,
                style: GoogleFonts.inter(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.redAccent,
                side: const BorderSide(color: Colors.redAccent, width: 1.2),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13)),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: GestureDetector(
            onTap: _isSaving ? null : _saveUserInfo,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: _isSaving
                    ? null
                    : const LinearGradient(
                        colors: [kPrimary, kPrimaryDeep],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                color: _isSaving ? kPrimary.withValues(alpha: 0.5) : null,
                borderRadius: BorderRadius.circular(13),
                boxShadow: _isSaving ? [] : const [kShadowLg],
              ),
              child: SizedBox(
                height: 50,
                child: Center(
                  child: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : Text(
                          strings.saveProfileBtn,
                          style: GoogleFonts.inter(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// A tappable option tile for the image source bottom sheet.
class _ImageSourceOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ImageSourceOption({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          color: kPrimary.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Icon(icon, size: 32, color: kPrimary),
            const SizedBox(height: 8),
            Text(
              label,
              style: GoogleFonts.inter(
                color: Theme.of(context).colorScheme.onSurface,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
