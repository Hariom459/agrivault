import 'dart:io';
import 'package:agrivault/providers/profile_provider.dart';
import 'package:agrivault/services/auth_service.dart';
import 'package:agrivault/services/database_helper.dart';
import 'package:flutter/material.dart';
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
  // --- STATE VARIABLES ---
  final AuthService _authService = AuthService();
  final DatabaseHelper _dbHelper = DatabaseHelper();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _companyController;

  File? _newProfileImageFile;
  String? _savedImagePath;

  // --- LIFECYCLE METHODS ---
  @override
  void initState() {
    super.initState();
    final user = _authService.currentUser;

    _nameController = TextEditingController(text: user?.displayName ?? '');
    _emailController = TextEditingController(text: user?.email ?? 'No email');
    _companyController = TextEditingController();

    _loadUserInfo();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _companyController.dispose();
    super.dispose();
  }

  // --- DATA HANDLING METHODS ---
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

    await _authService.updateDisplayName(_nameController.text.trim());
    await _dbHelper.updateUserCompany(userEmail, _companyController.text.trim());

    if (_newProfileImageFile != null) {
      await _dbHelper.updateUserProfileImage(userEmail, _newProfileImageFile!.path);
    }

    if (mounted) {
      Provider.of<ProfileProvider>(context, listen: false).loadProfile();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('User info saved!')),
      );
    }
  }

  Future<void> _pickImageWithPermission(ImageSource source) async {
    final permission = source == ImageSource.camera ? Permission.camera : Permission.photos;
    
    final status = await permission.request();

    if (status.isGranted) {
      _pickImage(source);
    } else if (status.isPermanentlyDenied) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Permission is required. Please enable it in app settings.')),
        );
        openAppSettings();
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Permission was denied.')),
        );
      }
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: source, imageQuality: 80);

    if (image != null) {
      final directory = await getApplicationDocumentsDirectory();
      final String fileName = p.basename(image.path);
      final File savedImage = await File(image.path).copy('${directory.path}/$fileName');

      setState(() {
        _newProfileImageFile = savedImage;
      });
    }
  }

  // --- UI BUILD METHODS ---
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1E4D9),
      body: SafeArea(
        child: Stack(
          children: [
            ListView(
              padding: const EdgeInsets.symmetric(horizontal: 18.0),
              children: [
                const SizedBox(height: 80),
                _buildProfileImage(),
                const SizedBox(height: 10),
                const Center(
                  child: Text(
                    'User Info',
                    style: TextStyle(color: Color(0xFFDB944B), fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(height: 24),
                _buildInfoCard(),
                const SizedBox(height: 30),
                _buildButtonRow(),
                const SizedBox(height: 40),
              ],
            ),
            Positioned(
              top: 20,
              left: 20,
              child: GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Image.asset(
                  'lib/assets/back_arrow.png',
                  width: 35,
                  height: 46,
                  fit: BoxFit.fill,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ✨ REVERTED: The dialog is now back to its original state without the "Remove Photo" option.
  void _showImagePickerPopup(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        child: Center(
          child: Container(
            width: 218,
            height: 119,
            decoration: BoxDecoration(
              color: const Color(0xFFECCBB4),
              borderRadius: BorderRadius.circular(25),
              border: Border.all(width: 2),
            ),
            child: Center(
              child: Container(
                width: 178,
                height: 92,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(13),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0x3F000000),
                      blurRadius: 4,
                      offset: const Offset(0, 0),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () {
                          Navigator.of(context).pop();
                          _pickImageWithPermission(ImageSource.camera);
                        },
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Image.asset('lib/assets/camera.png', width: 48, height: 48),
                            const SizedBox(height: 8),
                            const Text("Camera", style: TextStyle(color: Colors.black)),
                          ],
                        ),
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 60,
                      color: const Color(0xFFF2E4DA),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () {
                          Navigator.of(context).pop();
                          _pickImageWithPermission(ImageSource.gallery);
                        },
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Image.asset('lib/assets/gallery.png', width: 48, height: 48),
                            const SizedBox(height: 8),
                            const Text("Gallery", style: TextStyle(color: Colors.black)),
                          ],
                        ),
                      ),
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

  Widget _buildProfileImage() {
    final googlePhotoUrl = _authService.currentUser?.photoURL;
    ImageProvider imageProvider;

    if (_newProfileImageFile != null) {
      imageProvider = FileImage(_newProfileImageFile!);
    } else if (_savedImagePath != null && _savedImagePath!.isNotEmpty) {
      imageProvider = FileImage(File(_savedImagePath!));
    } else if (googlePhotoUrl != null) {
      imageProvider = NetworkImage(googlePhotoUrl);
    } else {
      imageProvider = const AssetImage('lib/assets/user_icon.png');
    }

    return GestureDetector(
      onTap: () => _showImagePickerPopup(context),
      child: Center(
        child: Container(
          width: 102,
          height: 101,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: const Color(0xFFDB944B), width: 1),
            image: DecorationImage(
              image: imageProvider,
              fit: BoxFit.cover,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoCard() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildLabel('Name'),
          const SizedBox(height: 5),
          _buildInputField(_nameController, 'Enter your Name'),
          const SizedBox(height: 20),
          _buildLabel('Company Name'),
          const SizedBox(height: 5),
          _buildInputField(_companyController, 'Enter Company Name'),
          const SizedBox(height: 20),
          _buildLabel('E-mail ID'),
          const SizedBox(height: 5),
          _buildInputField(_emailController, 'Enter E-mail ID', readOnly: true),
        ],
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        color: Color(0xFFDB944B),
        fontSize: 15,
        fontFamily: 'Inter',
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Widget _buildInputField(TextEditingController controller, String hint, {bool readOnly = false}) {
    return Container(
      height: 43,
      decoration: BoxDecoration(
        color: readOnly ? Colors.grey.shade200 : const Color(0xFFFCFCFC),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFDB944B), width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Center(
          child: TextField(
            controller: controller,
            readOnly: readOnly,
            style: TextStyle(
              fontSize: 15,
              fontFamily: 'Inter',
              fontWeight: FontWeight.w400,
              color: readOnly ? Colors.grey.shade600 : Colors.black,
            ),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: const TextStyle(color: Color(0xFF9B9B9B)),
              border: InputBorder.none,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildButtonRow() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDB944B),
              fixedSize: const Size(130, 44),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () async {
              await _authService.signOut();
              if (mounted) {
                Navigator.pushNamedAndRemoveUntil(context, '/', (route) => false);
              }
            },
            icon: Image.asset("lib/assets/logout.png", width: 18, height: 18),
            label: const Text(
              'Logout',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontFamily: 'Inter',
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDB944B),
              fixedSize: const Size(130, 44),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: _saveUserInfo,
            child: const Text(
              'Save',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontFamily: 'Inter',
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
