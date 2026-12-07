import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:nutribytev01/supabase/supabase_init.dart';
import 'package:nutribytev01/features/profile/profile.dart';
import 'package:nutribytev01/features/settings/privacy.dart';
import 'package:nutribytev01/features/settings/support.dart';
import 'package:nutribytev01/features/settings/info.dart'; // <-- ADDED IMPORT
import 'package:nutribytev01/features/auth/login.dart';
import 'package:nutribytev01/supabase/auth_controller.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> with SingleTickerProviderStateMixin {
  final _supabase = SupabaseManager().client;
  final _authController = AuthController();

  String _userAvatarUrl = '';
  String _userName = 'User';
  bool _isLoading = true;

  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOutQuart,
    );

    _loadUserData();

    // Listen for profile changes to silently update the header
    ProfileScreen.profileNotifier.addListener(_onProfileUpdated);
  }

  void _onProfileUpdated() {
    if (mounted) _loadUserData(silent: true);
  }

  @override
  void dispose() {
    ProfileScreen.profileNotifier.removeListener(_onProfileUpdated);
    _fadeController.dispose();
    super.dispose();
  }

  Future<void> _loadUserData({bool silent = false}) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return;

    if (!silent) setState(() => _isLoading = true);

    try {
      final profile = await _supabase.from('profiles').select().eq('id', userId).single();

      if (mounted) {
        setState(() {
          _userAvatarUrl = profile['avatar_url'] ?? '';
          _userName = profile['username'] ?? 'User';
          if (!silent) _isLoading = false;
        });
        if (!silent) _fadeController.forward();
      }
    } catch (e) {
      if (mounted && !silent) setState(() => _isLoading = false);
    }
  }

  String _getGreeting() {
    final h = DateTime.now().hour;
    return h < 12 ? 'Good Morning' : (h < 17 ? 'Good Afternoon' : 'Good Evening');
  }

  Future<void> _handleLogout() async {
    final bool? confirm = await showGeneralDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierLabel: '',
      barrierColor: Colors.black.withOpacity(0.2), // Lighter barrier for more elegance
      transitionDuration: const Duration(milliseconds: 250),
      pageBuilder: (context, anim1, anim2) => const SizedBox(),
      transitionBuilder: (context, anim1, anim2, child) {
        return BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8), // Increased blur for a deeper glass effect
          child: FadeTransition(
            opacity: anim1,
            child: ScaleTransition(
              scale: CurvedAnimation(parent: anim1, curve: Curves.easeOutBack),
              child: AlertDialog(
                backgroundColor: Colors.white.withOpacity(0.9), // Slight transparency
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      "Sign Out",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1C1C1E),
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      "Are you sure you want to end\nyour current session?",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.w500,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 28),
                    Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () => Navigator.pop(context, false),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              decoration: BoxDecoration(
                                color: Colors.grey.withOpacity(0.08),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Center(
                                child: Text(
                                  "Cancel",
                                  style: TextStyle(
                                    color: Colors.grey.shade600,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: GestureDetector(
                            onTap: () => Navigator.pop(context, true),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFF3B30),
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFFFF3B30).withOpacity(0.2),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                  )
                                ],
                              ),
                              child: const Center(
                                child: Text(
                                  "Sign Out",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );

    if (confirm == true) {
      await _authController.signOut();
      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const LoginScreen()),
              (route) => false,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      body: _isLoading
          ? const Center(child: CupertinoActivityIndicator(radius: 15))
          : FadeTransition(
        opacity: _fadeAnimation,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverSafeArea(
              bottom: false,
              sliver: SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
                sliver: SliverToBoxAdapter(
                  child: _buildHeader(),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 140),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  const SizedBox(height: 15),
                  _buildSectionTitle("Support & Feedback"),
                  const SizedBox(height: 10),
                  _buildSettingsGroup([
                    _buildSettingItem(
                      icon: Icons.headset_mic_outlined,
                      color: const Color(0xFF5856D6),
                      title: "Contact Support",
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SupportScreen())),
                    ),
                    // --- ADDED INFO ROW HERE ---
                    _buildSettingItem(
                      icon: Icons.info_outline,
                      color: const Color(0xFFFF9500),
                      title: "Info",
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const InfoScreen())),
                    ),
                    _buildSettingItem(
                      icon: Icons.lock_outline,
                      color: Colors.grey,
                      title: "Privacy Policy",
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PrivacyScreen())),
                    ),
                  ]),
                  const SizedBox(height: 24),
                  _buildSectionTitle("Account"),
                  const SizedBox(height: 10),
                  _buildSettingsGroup([
                    _buildSettingItem(
                      icon: Icons.logout,
                      color: Colors.redAccent,
                      title: "Log Out",
                      onTap: _handleLogout,
                      isDestructive: true,
                    ),
                  ]),
                  const SizedBox(height: 40),
                  Center(
                    child: Column(
                      children: [
                        Text(
                          "NutriBytes v1.0.0",
                          style: TextStyle(color: Colors.grey.shade400, fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 4),
                      ],
                    ),
                  ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- UPDATED PREMIUM HEADER ---
  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_getGreeting(), style: TextStyle(fontSize: 15, color: Colors.black.withOpacity(0.5))),
              const SizedBox(height: 2),
              Text(
                  _userName,
                  style: const TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -1,
                      color: Color(0xFF1C1C1E)
                  ),
                  overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        GestureDetector(
          onTap: () async {
            final changed = await Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen()));
            if (changed == true) {
              _loadUserData(silent: true);
            }
          },
          child: Container(
            padding: const EdgeInsets.all(2.5), // Space for the ring
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [const Color(0xFF00bf63).withOpacity(0.6), const Color(0xFF00C7BE).withOpacity(0.6)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(color: const Color(0xFF00bf63).withOpacity(0.25), blurRadius: 16, offset: const Offset(0, 4))
              ],
            ),
            child: CircleAvatar(
              radius: 25,
              backgroundColor: const Color(0xFFFAFAFA),
              backgroundImage: _userAvatarUrl.isNotEmpty ? NetworkImage(_userAvatarUrl) : null,
              child: _userAvatarUrl.isEmpty ? const Icon(Icons.person, color: Colors.grey) : null,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 10),
      child: Text(
        title,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.grey, letterSpacing: 0.8),
      ),
    );
  }

  Widget _buildSettingsGroup(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: const Color(0xFF1D1D35).withOpacity(0.04), blurRadius: 20, offset: const Offset(0, 8)),
        ],
      ),
      child: Column(
        children: children.asMap().entries.map((entry) {
          final index = entry.key;
          final widget = entry.value;
          final isLast = index == children.length - 1;
          return Column(
            children: [
              widget,
              if (!isLast) Divider(height: 1, color: Colors.grey.withOpacity(0.08), indent: 64),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _buildSettingItem({
    required IconData icon,
    required Color color,
    required String title,
    String? value,
    required VoidCallback onTap,
    bool isDestructive = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(14)),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                title,
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: isDestructive ? Colors.red : const Color(0xFF1C1C1E)),
              ),
            ),
            if (value != null) ...[
              Text(value, style: TextStyle(fontSize: 14, color: Colors.grey.shade400, fontWeight: FontWeight.w500)),
              const SizedBox(width: 8),
            ],
            Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Colors.grey.shade300),
          ],
        ),
      ),
    );
  }
}