import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

// ─────────────────────────────────────────────
//  Theme constants  (replaces AppColors import)
// ─────────────────────────────────────────────
class _K {
  static const Color green        = Color(0xFF1B8A4A);
  static const Color greenDark    = Color(0xFF145F34);
  static const Color greenLight   = Color(0xFF4CAF50);
  static const Color greenSurface = Color(0xFFE8F5E9);
  static const Color white        = Colors.white;
  static const Color bg           = Color(0xFFF4FAF5);
  static const Color textDark     = Color(0xFF1A2F1E);
  static const Color textMid      = Color(0xFF4E6B52);
}

// ═══════════════════════════════════════════════════════════════════════
//  EDIT PROFILE
// ═══════════════════════════════════════════════════════════════════════
class Editprofiles extends StatefulWidget {
  const Editprofiles({super.key});

  @override
  State<Editprofiles> createState() => _EditprofileState();
}

class _EditprofileState extends State<Editprofiles> {
  // ── Existing state (unchanged) ────────────────────────────────────────
  final _formKey = GlobalKey<FormState>();

  String _fullName = '';
  String _email    = '';
  String _phone    = '';
  String _address  = '';
  String _city     = '';
  String _profilePicUrl = '';

  bool _isLoading = false;

  final _nameFocusNode    = FocusNode();
  final _emailFocusNode   = FocusNode();
  final _phoneFocusNode   = FocusNode();
  final _addressFocusNode = FocusNode();
  final _cityFocusNode    = FocusNode();

  File? _selectedImage;

  // ── New state ────────────────────────────────────────────────────────
  bool _hasChanges = false;   // track unsaved changes
  // Track original values to detect changes
  String _origName = '', _origPhone = '', _origAddress = '', _origCity = '';

  // ════════════════════════════════════════════════════════════════════
  //  Lifecycle (existing logic unchanged)
  // ════════════════════════════════════════════════════════════════════
  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  @override
  void dispose() {
    _nameFocusNode.dispose();
    _emailFocusNode.dispose();
    _phoneFocusNode.dispose();
    _addressFocusNode.dispose();
    _cityFocusNode.dispose();
    super.dispose();
  }

  // ── Existing methods (unchanged) ──────────────────────────────────────
  Future<void> _loadUserData() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();
        if (doc.exists) {
          final data = doc.data() ?? {};
          setState(() {
            _fullName      = data['fullName'] ?? '';
            _email         = data['email']    ?? '';
            _phone         = data['phone']    ?? '';
            _address       = data['address']  ?? '';
            _city          = data['city']     ?? '';
            _profilePicUrl = data['profileImage'] ?? '';
            // snapshot originals for change detection
            _origName    = _fullName;
            _origPhone   = _phone;
            _origAddress = _address;
            _origCity    = _city;
          });
        }
      }
    } catch (e) {
      debugPrint("Error loading user data: $e");
    }
  }

  Future<void> _pickImage() async {
    // New: show source picker sheet
    final source = await _showImageSourceSheet();
    if (source == null) return;

    final picker = ImagePicker();
    final picked = await picker.pickImage(
        source: source, imageQuality: 75);
    if (picked != null) {
      setState(() {
        _selectedImage = File(picked.path);
        _hasChanges    = true;
      });
    }
  }

  Future<String?> _uploadProfilePicture(File image) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return null;
      final ref = FirebaseStorage.instance
          .ref()
          .child('profile_pics')
          .child('${user.uid}.jpg');
      await ref.putFile(image);
      return await ref.getDownloadURL();
    } catch (e) {
      debugPrint("Error uploading profile picture: $e");
      return null;
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        String? imageUrl = _profilePicUrl;
        if (_selectedImage != null) {
          final uploaded = await _uploadProfilePicture(_selectedImage!);
          if (uploaded != null) imageUrl = uploaded;
        }

        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .update({
          'fullName'    : _fullName,
          'email'       : _email,
          'phone'       : _phone,
          'address'     : _address,
          'city'        : _city,
          'profileImage': imageUrl,
          'updatedAt'   : Timestamp.now(),
        });

        setState(() {
          _profilePicUrl = imageUrl ?? _profilePicUrl;
          _selectedImage = null;
          _hasChanges    = false;
          _origName      = _fullName;
          _origPhone     = _phone;
          _origAddress   = _address;
          _origCity      = _city;
        });

        if (mounted) {
          _showSuccessSnack();
          Future.delayed(const Duration(milliseconds: 1200),
                  () => Navigator.pop(context));
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Update failed: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ════════════════════════════════════════════════════════════════════
  //  New helpers
  // ════════════════════════════════════════════════════════════════════
  void _markChanged() {
    if (!_hasChanges) setState(() => _hasChanges = true);
  }

  void _showSuccessSnack() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Icon(Icons.check_circle_rounded, color: _K.white, size: 18),
            SizedBox(width: 10),
            Text('Profile updated successfully!',
                style: TextStyle(fontWeight: FontWeight.w600)),
          ],
        ),
        backgroundColor: _K.green,
        behavior: SnackBarBehavior.floating,
        shape:
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  Future<ImageSource?> _showImageSourceSheet() {
    return showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        decoration: const BoxDecoration(
          color: _K.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2)),
            ),
            const SizedBox(height: 16),
            const Text("Choose Photo Source",
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: _K.textDark)),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _sourceOption(
                    Icons.photo_library_outlined,
                    'Gallery',
                        () => Navigator.pop(context, ImageSource.gallery),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _sourceOption(
                    Icons.camera_alt_outlined,
                    'Camera',
                        () => Navigator.pop(context, ImageSource.camera),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _sourceOption(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          color: _K.greenSurface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.green.shade200),
        ),
        child: Column(
          children: [
            Icon(icon, color: _K.green, size: 28),
            const SizedBox(height: 6),
            Text(label,
                style: const TextStyle(
                    color: _K.green,
                    fontWeight: FontWeight.w600,
                    fontSize: 13)),
          ],
        ),
      ),
    );
  }

  // ── Discard changes confirmation ──────────────────────────────────────
  Future<bool> _confirmDiscard() async {
    if (!_hasChanges) return true;
    return await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18)),
        title: const Text("Discard Changes?",
            style: TextStyle(
                fontWeight: FontWeight.bold, color: _K.textDark)),
        content: const Text(
            "You have unsaved changes. Are you sure you want to leave?",
            style: TextStyle(color: Colors.grey)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            style:
            TextButton.styleFrom(foregroundColor: _K.green),
            child: const Text("Keep Editing"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: _K.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text("Discard"),
          ),
        ],
      ),
    ) ??
        false;
  }

  // ════════════════════════════════════════════════════════════════════
  //  BUILD
  // ════════════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_hasChanges,
      onPopInvoked: (didPop) async {
        if (!didPop && _hasChanges) {
          final ok = await _confirmDiscard();
          if (ok && mounted) Navigator.pop(context);
        }
      },
      child: Scaffold(
        backgroundColor: _K.bg,
        appBar: AppBar(
          backgroundColor: _K.green,
          elevation: 0,
          centerTitle: true,
          iconTheme: const IconThemeData(color: _K.white),
          title: const Text(
            'Edit Profile',
            style: TextStyle(
                color: _K.white,
                fontWeight: FontWeight.bold,
                fontSize: 17),
          ),
          // Unsaved indicator (new)
          actions: [
            if (_hasChanges)
              Padding(
                padding: const EdgeInsets.only(right: 14),
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'Unsaved',
                      style: TextStyle(
                          color: _K.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ),
          ],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 40),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Avatar section ───────────────────────────────────
                _buildAvatarSection(),

                const SizedBox(height: 30),

                // ── Personal Info section ────────────────────────────
                _sectionLabel(Icons.person_outline_rounded, "Personal Info"),
                const SizedBox(height: 12),
                _buildCard([
                  _buildTextField(
                    label:     'Full Name',
                    value:     _fullName,
                    icon:      Icons.badge_outlined,
                    onChanged: (v) { _fullName = v; _markChanged(); },
                    focusNode: _nameFocusNode,
                    nextFocus: _emailFocusNode,
                  ),
                  _buildTextField(
                    label:     'Email',
                    value:     _email,
                    icon:      Icons.email_outlined,
                    onChanged: (v) { _email = v; _markChanged(); },
                    focusNode: _emailFocusNode,
                    nextFocus: _phoneFocusNode,
                    inputType: TextInputType.emailAddress,
                    readOnly:  true,   // email usually not editable
                  ),
                  _buildTextField(
                    label:     'Phone Number',
                    value:     _phone,
                    icon:      Icons.phone_outlined,
                    onChanged: (v) { _phone = v; _markChanged(); },
                    focusNode: _phoneFocusNode,
                    nextFocus: _addressFocusNode,
                    inputType: TextInputType.phone,
                  ),
                ]),

                const SizedBox(height: 20),

                // ── Location section ─────────────────────────────────
                _sectionLabel(Icons.location_on_outlined, "Location"),
                const SizedBox(height: 12),
                _buildCard([
                  _buildTextField(
                    label:     'Address',
                    value:     _address,
                    icon:      Icons.home_outlined,
                    onChanged: (v) { _address = v; _markChanged(); },
                    focusNode: _addressFocusNode,
                    nextFocus: _cityFocusNode,
                    maxLines:  2,
                  ),
                  _buildTextField(
                    label:     'City',
                    value:     _city,
                    icon:      Icons.location_city_outlined,
                    onChanged: (v) { _city = v; _markChanged(); },
                    focusNode: _cityFocusNode,
                    nextFocus: null,
                  ),
                ]),

                const SizedBox(height: 32),

                // ── Save button ──────────────────────────────────────
                _buildSaveButton(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ════════════════════════════════════════════════════════════════════
  //  Widget builders
  // ════════════════════════════════════════════════════════════════════

  // ── Avatar ───────────────────────────────────────────────────────────
  Widget _buildAvatarSection() {
    final ImageProvider? imgProvider = _selectedImage != null
        ? FileImage(_selectedImage!)
        : (_profilePicUrl.isNotEmpty
        ? NetworkImage(_profilePicUrl)
        : null);

    return Center(
      child: Column(
        children: [
          GestureDetector(
            onTap: _pickImage,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Outer ring
                Container(
                  width: 110,
                  height: 110,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: _K.green, width: 3),
                  ),
                ),
                // Avatar
                CircleAvatar(
                  radius: 50,
                  backgroundColor: _K.greenSurface,
                  backgroundImage: imgProvider,
                  child: imgProvider == null
                      ? const Icon(Icons.person_rounded,
                      size: 46, color: _K.green)
                      : null,
                ),
                // Camera overlay on hover
                Positioned(
                  bottom: 4,
                  right: 4,
                  child: Container(
                    padding: const EdgeInsets.all(7),
                    decoration: const BoxDecoration(
                        color: _K.green, shape: BoxShape.circle),
                    child: const Icon(Icons.camera_alt_rounded,
                        color: _K.white, size: 16),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            _selectedImage != null
                ? "New photo selected — tap Save to apply"
                : "Tap avatar to change photo",
            style: TextStyle(
                fontSize: 12,
                color: _selectedImage != null
                    ? _K.green
                    : Colors.grey.shade400),
          ),
        ],
      ),
    );
  }

  // ── Section label ─────────────────────────────────────────────────────
  Widget _sectionLabel(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 17, color: _K.green),
        const SizedBox(width: 7),
        Text(
          text,
          style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: _K.textDark),
        ),
      ],
    );
  }

  // ── Card wrapper ──────────────────────────────────────────────────────
  Widget _buildCard(List<Widget> children) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
      decoration: BoxDecoration(
        color: _K.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: _K.green.withOpacity(0.07),
              blurRadius: 10,
              offset: const Offset(0, 3))
        ],
      ),
      child: Column(children: children),
    );
  }

  // ── Text field (existing logic, new green style) ──────────────────────
  Widget _buildTextField({
    required String label,
    required String value,
    required IconData icon,
    required Function(String) onChanged,
    required FocusNode focusNode,
    required FocusNode? nextFocus,
    TextInputType inputType = TextInputType.text,
    bool readOnly = false,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: TextFormField(
        initialValue: value,
        keyboardType: inputType,
        focusNode: focusNode,
        readOnly: readOnly,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          labelStyle:
          const TextStyle(color: _K.textMid, fontSize: 13),
          prefixIcon: Icon(icon, color: _K.green, size: 19),
          suffixIcon: readOnly
              ? const Icon(Icons.lock_outline_rounded,
              size: 15, color: Colors.grey)
              : null,
          filled: true,
          fillColor: readOnly ? const Color(0xFFF0F4F0) : _K.white,
          contentPadding: const EdgeInsets.symmetric(
              vertical: 14, horizontal: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide:
            const BorderSide(color: _K.green, width: 1.5),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide:
            const BorderSide(color: Colors.redAccent, width: 1.2),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide:
            const BorderSide(color: Colors.redAccent, width: 1.5),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
                color: Colors.green.shade100, width: 1),
          ),
        ),
        onChanged: onChanged,
        textInputAction:
        nextFocus != null ? TextInputAction.next : TextInputAction.done,
        onFieldSubmitted: (_) {
          if (nextFocus != null)
            FocusScope.of(context).requestFocus(nextFocus);
        },
        validator: readOnly
            ? null
            : (v) => (v == null || v.trim().isEmpty)
            ? 'Please enter $label'
            : null,
      ),
    );
  }

  // ── Save button ───────────────────────────────────────────────────────
  Widget _buildSaveButton() {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: _isLoading
          ? Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                  color: _K.green, strokeWidth: 2.5),
            ),
            const SizedBox(width: 12),
            Text('Saving...',
                style: TextStyle(
                    color: Colors.grey.shade500, fontSize: 14)),
          ],
        ),
      )
          : ElevatedButton.icon(
        onPressed: _saveProfile,
        style: ElevatedButton.styleFrom(
          backgroundColor: _hasChanges ? _K.green : Colors.grey.shade300,
          foregroundColor: _K.white,
          elevation: _hasChanges ? 2 : 0,
          shadowColor: _K.green.withOpacity(0.35),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(30)),
        ),
        icon: const Icon(Icons.save_rounded, size: 20),
        label: Text(
          _hasChanges ? 'Save Changes' : 'No Changes',
          style: const TextStyle(
              fontWeight: FontWeight.bold, fontSize: 16),
        ),
      ),
    );
  }
}

// ── Constant shorthand ───────────────────────────────────────────────
extension _KExtra on _K {
  static const Color greenSurface = Color(0xFFE8F5E9);
  static const Color textMid      = Color(0xFF4E6B52);
}