import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:image_picker/image_picker.dart';
import 'package:nutribytev01/supabase/supabase_init.dart';
import 'package:nutribytev01/data/services/profile_service.dart';

// IMPORTANT: Adjust this import path to point to your actual admin.dart file
import 'package:nutribytev01/features/admin/admin.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  // --- THIS IS THE GLOBAL NOTIFIER FIX ---
  // It must be here inside the main StatefulWidget class, NOT the State class.
  static final ValueNotifier<bool> profileNotifier = ValueNotifier(false);

  @override
  _ProfileScreenState createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> with SingleTickerProviderStateMixin {
  final _supabase = SupabaseManager().client;
  final _formKey = GlobalKey<FormState>();

  final _usernameController = TextEditingController();

  bool _isLoading = true;
  bool _isEditing = false;
  bool _isSaving = false;
  bool _isUploadingAvatar = false;

  // Track if the user made any changes to trigger a silent refresh
  bool _hasChanges = false;

  String? _email;
  String? _avatarUrl;
  String? _userId;
  DateTime? _createdAt;
  int _totalScans = 0;
  int _totalFavorites = 0;
  bool _isAdmin = false;

  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  static const Color kPrimaryGreen = Color(0xFF00BF63);

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOut,
    );
    _loadProfile();
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    setState(() => _isLoading = true);

    try {
      final user = _supabase.auth.currentUser;
      if (user == null) throw Exception('No user logged in');

      _userId = user.id;
      _email = user.email;

      final profileData = await ProfileService.instance.getProfile(user.id);
      final scansData = await ProfileService.instance.getScans(user.id);
      final favoritesData = await ProfileService.instance.getFavorites(user.id);

      if (mounted) {
        setState(() {
          _usernameController.text = profileData['username'] ?? '';
          _avatarUrl = profileData['avatar_url'];
          
          final createdAtRaw = profileData['created_at'];
          if (createdAtRaw != null) {
            _createdAt = DateTime.tryParse(createdAtRaw.toString());
          }
          
          _isAdmin = profileData['role'] == 'admin';
          _totalScans = scansData.length;
          _totalFavorites = favoritesData.length;
          _isLoading = false;
        });
        _fadeController.forward();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        _fadeController.forward();
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error loading profile: $e')));
      }
    }
  }

  void _showPremiumPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade200, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 24),
            const Text("Change Profile Picture", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildPickerOption(Icons.camera_alt_rounded, "Camera", () {
                  Navigator.pop(context);
                  _uploadAvatar(ImageSource.camera);
                }),
                _buildPickerOption(Icons.photo_library_rounded, "Gallery", () {
                  Navigator.pop(context);
                  _uploadAvatar(ImageSource.gallery);
                }),
              ],
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildPickerOption(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: kPrimaryGreen.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: kPrimaryGreen, size: 28),
          ),
          const SizedBox(height: 8),
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Future<void> _uploadAvatar(ImageSource source) async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(
      source: source,
      imageQuality: 40,
      maxWidth: 300,
      maxHeight: 300,
    );

    if (image == null || _userId == null) return;

    setState(() => _isUploadingAvatar = true);

    try {
      final File file = File(image.path);
      final String fileExt = image.path.split('.').last;
      final String fileName = '${_userId}_${DateTime.now().millisecondsSinceEpoch}.$fileExt';
      final String filePath = '$_userId/$fileName';

      final String newAvatarUrl = await ProfileService.instance.uploadAvatar(_userId!, file, filePath);

      await ProfileService.instance.updateProfile(_userId!, {'avatar_url': newAvatarUrl});

      if (mounted) {
        setState(() {
          _avatarUrl = newAvatarUrl;
          _isUploadingAvatar = false;
          _hasChanges = true;
        });

        // --- TRIGGER GLOBAL REFRESH ---
        ProfileScreen.profileNotifier.value = !ProfileScreen.profileNotifier.value;
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isUploadingAvatar = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error uploading avatar: $e')));
      }
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      await ProfileService.instance.updateProfile(_userId!, {
        'username': _usernameController.text.trim(),
        'updated_at': DateTime.now().toIso8601String(),
      });

      if (mounted) {
        setState(() {
          _isEditing = false;
          _isSaving = false;
          _hasChanges = true;
        });

        // --- TRIGGER GLOBAL REFRESH ---
        ProfileScreen.profileNotifier.value = !ProfileScreen.profileNotifier.value;
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error saving profile: $e')));
      }
    }
  }

  String _getJoinedDate() {
    if (_createdAt == null) return '';
    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return 'Joined ${months[_createdAt!.month - 1]} ${_createdAt!.year}';
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, dynamic result) {
        if (didPop) return;
        Navigator.pop(context, _hasChanges);
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFFAFAFA),
        resizeToAvoidBottomInset: false,
        body: SafeArea(
          child: _isLoading
              ? const Center(child: CupertinoActivityIndicator(radius: 15))
              : FadeTransition(
            opacity: _fadeAnimation,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Column(
                children: [
                  _buildAppBar(),
                  const SizedBox(height: 20),
                  _buildHeaderSection(),
                  const Spacer(flex: 2),

                  _buildStatsRow(),

                  if (_isAdmin) ...[
                    const SizedBox(height: 16),
                    _buildAdminCard(),
                  ],

                  const Spacer(flex: 3),
                  _buildActionButtons(),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    return Padding(
      padding: const EdgeInsets.only(top: 10.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            padding: EdgeInsets.zero,
            alignment: Alignment.centerLeft,
            icon: const Icon(CupertinoIcons.back, color: Color(0xFF1C1C1E)),
            onPressed: () => Navigator.pop(context, _hasChanges),
          ),
          const Text(
            'Profile',
            style: TextStyle(
              color: Color(0xFF1C1C1E),
              fontSize: 18,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(width: 48),
        ],
      ),
    );
  }

  Widget _buildHeaderSection() {
    return Form(
      key: _formKey,
      child: Column(
        children: [
          Stack(
            alignment: Alignment.bottomRight,
            children: [
              // --- ADDED THE GLOWING GRADIENT RING HERE ---
              Container(
                padding: const EdgeInsets.all(4), // Space for the ring thickness
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [kPrimaryGreen.withOpacity(0.6), const Color(0xFF00C7BE).withOpacity(0.6)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: kPrimaryGreen.withOpacity(0.25),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    )
                  ],
                ),
                child: CircleAvatar(
                  radius: 60,
                  backgroundColor: const Color(0xFFFAFAFA), // Matched bg color
                  backgroundImage: _avatarUrl != null && _avatarUrl!.isNotEmpty
                      ? NetworkImage(_avatarUrl!)
                      : null,
                  child: _isUploadingAvatar
                      ? const CupertinoActivityIndicator(color: kPrimaryGreen)
                      : (_avatarUrl == null || _avatarUrl!.isEmpty)
                      ? const Icon(Icons.person, size: 55, color: Colors.grey)
                      : null,
                ),
              ),
              if (_isEditing)
                GestureDetector(
                  onTap: _isUploadingAvatar ? null : _showPremiumPicker,
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: kPrimaryGreen,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3),
                    ),
                    child: const Icon(Icons.camera_alt, size: 20, color: Colors.white),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 24),
          if (_isEditing)
            SizedBox(
              width: 220,
              child: TextFormField(
                controller: _usernameController,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                  color: Color(0xFF1C1C1E),
                ),
                decoration: InputDecoration(
                  hintText: 'Username',
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  border: const UnderlineInputBorder(
                    borderSide: BorderSide(color: Colors.grey),
                  ),
                  enabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  focusedBorder: const UnderlineInputBorder(
                    borderSide: BorderSide(color: kPrimaryGreen, width: 2),
                  ),
                ),
                validator: (value) => (value == null || value.trim().length < 3) ? 'Too short' : null,
              ),
            )
          else
            Text(
              _usernameController.text.isNotEmpty ? _usernameController.text : 'User',
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
                color: Color(0xFF1C1C1E),
              ),
            ),
          const SizedBox(height: 12),
          Text(
            _email ?? 'No email linked',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1C1C1E),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _getJoinedDate(),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: Colors.grey.shade500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRow() {
    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            Icons.qr_code_scanner_rounded,
            _totalScans.toString(),
            'Total Scans',
            kPrimaryGreen,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildStatCard(
            Icons.favorite_rounded,
            _totalFavorites.toString(),
            'Favorites',
            const Color(0xFFFF3B30),
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(IconData icon, String val, String label, Color color) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 32),
          const SizedBox(height: 12),
          Text(val, style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: color)),
          Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: color.withOpacity(0.8))),
        ],
      ),
    );
  }

  Widget _buildAdminCard() {
    return GestureDetector(
      onTap: () async {
        await Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminScreen()));
        _hasChanges = true;
        ProfileScreen.profileNotifier.value = !ProfileScreen.profileNotifier.value;
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF1C1C1E),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.15),
              blurRadius: 15,
              offset: const Offset(0, 8),
            )
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.admin_panel_settings_rounded, color: Colors.white, size: 28),
            ),
            const SizedBox(width: 16),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Admin Panel", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                  SizedBox(height: 4),
                  Text("Manage products & platform", style: TextStyle(fontSize: 13, color: Colors.white70)),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white54, size: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButtons() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: _isSaving
            ? null
            : (_isEditing ? _saveProfile : () => setState(() => _isEditing = true)),
        style: ElevatedButton.styleFrom(
          backgroundColor: kPrimaryGreen,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: _isSaving
            ? const CupertinoActivityIndicator(color: Colors.white)
            : Text(
          _isEditing ? 'Save Changes' : 'Edit Profile',
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}