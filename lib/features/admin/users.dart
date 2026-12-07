import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:nutribytev01/supabase/supabase_init.dart';
import 'package:url_launcher/url_launcher.dart';

class UserManagementScreen extends StatefulWidget {
  const UserManagementScreen({super.key});
  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen> {
  final _supabase = SupabaseManager().client;
  List<Map<String, dynamic>> _users = [];
  List<Map<String, dynamic>> _filteredUsers = [];
  final TextEditingController _searchController = TextEditingController();
  bool _isLoading = true;

  // Color palette
  static const _bg = Color(0xFFF5F5F7);
  static const _surface = Colors.white;
  static const _dark = Color(0xFF151517);
  static const _green = Color(0xFF00bf63);
  static const _blue = Color(0xFF007AFF);
  static const _red = Color(0xFFFF3B30);

  @override
  void initState() {
    super.initState();
    _loadUsers();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadUsers() async {
    setState(() => _isLoading = true);
    try {
      final data = await _supabase.from('profiles').select().order('created_at', ascending: false);
      setState(() {
        _users = List<Map<String, dynamic>>.from(data);
        _filteredUsers = _users;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  void _onSearchChanged() {
    final query = _searchController.text.toLowerCase().trim();
    setState(() {
      if (query.isEmpty) {
        _filteredUsers = List.from(_users);
      } else {
        _filteredUsers = _users.where((u) {
          final name = (u['full_name'] ?? '').toString().toLowerCase();
          final username = (u['username'] ?? '').toString().toLowerCase();
          final email = (u['email'] ?? '').toString().toLowerCase();
          return name.contains(query) || username.contains(query) || email.contains(query);
        }).toList();
      }
    });
  }

  Future<void> _toggleRole(String userId, String newRole) async {
    try {
      await _supabase.from('profiles').update({'role': newRole}).eq('id', userId);
      _loadUsers(); // Refresh background list
    } catch (e) {
      _showToast("Error updating role");
    }
  }

  Future<void> _deleteUser(String userId) async {
    try {
      await _supabase.from('profiles').delete().eq('id', userId);
      _showToast("User profile deleted.");
      _loadUsers();
    } catch (e) {
      _showToast("Cannot delete user (Dependent records exist).");
    }
  }

  Future<void> _sendEmail(String email) async {
    final Uri emailUri = Uri(
      scheme: 'mailto',
      path: email,
    );
    if (await canLaunchUrl(emailUri)) {
      await launchUrl(emailUri);
    } else {
      _showToast("Could not open email client.");
    }
  }

  void _showToast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(fontWeight: FontWeight.w600)),
        backgroundColor: _dark,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  String _formatDate(String? dateStr) {
    if (dateStr == null) return 'Unknown';
    try {
      final date = DateTime.parse(dateStr);
      final List<String> months = [
        'January', 'February', 'March', 'April', 'May', 'June',
        'July', 'August', 'September', 'October', 'November', 'December'
      ];
      return "${months[date.month - 1]} ${date.day}, ${date.year}";
    } catch (e) {
      return 'Invalid Date';
    }
  }

  void _showUserDetails(Map<String, dynamic> user) {
    bool isAdmin = user['role'] == 'admin';

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Container(
              height: MediaQuery.of(context).size.height * 0.85,
              decoration: const BoxDecoration(
                color: _bg,
                borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
              ),
              child: Column(
                children: [
                  // Drag Handle
                  Container(
                    margin: const EdgeInsets.only(top: 12, bottom: 20),
                    height: 5,
                    width: 40,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),

                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 40),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // Large Avatar
                          Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 20, offset: const Offset(0, 10))],
                            ),
                            child: CircleAvatar(
                              radius: 50,
                              backgroundColor: Colors.white,
                              backgroundImage: user['avatar_url'] != null ? NetworkImage(user['avatar_url']) : null,
                              child: user['avatar_url'] == null ? const Icon(Icons.person, size: 40, color: Colors.grey) : null,
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Name & Username
                          Text(
                            user['full_name'] ?? user['username'] ?? 'Unknown User',
                            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: _dark, letterSpacing: -0.5),
                            textAlign: TextAlign.center,
                          ),
                          if (user['full_name'] != null && user['username'] != null)
                            Text(
                              "@${user['username']}",
                              style: TextStyle(fontSize: 15, color: Colors.grey.shade500, fontWeight: FontWeight.w600),
                            ),

                          const SizedBox(height: 32),

                          // Details Card
                          Container(
                            decoration: BoxDecoration(
                              color: _surface,
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(color: Colors.black.withOpacity(0.03), width: 1),
                              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 20, offset: const Offset(0, 8))],
                            ),
                            child: Column(
                              children: [
                                _buildDetailRow(Icons.email_outlined, "Email", user['email'] ?? 'Not provided'),
                                _buildDivider(),
                                _buildDetailRow(Icons.phone_outlined, "Phone", user['phone'] ?? 'Not provided'),
                                _buildDivider(),
                                _buildDetailRow(Icons.calendar_today_outlined, "Joined", _formatDate(user['created_at']), isLast: true),
                              ],
                            ),
                          ),
                          const SizedBox(height: 32),

                          // Admin Toggle Card
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                            decoration: BoxDecoration(
                              color: _surface,
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(color: Colors.black.withOpacity(0.03), width: 1),
                              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 20, offset: const Offset(0, 8))],
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(color: _green.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                                      child: const Icon(Icons.admin_panel_settings_rounded, color: _green, size: 20),
                                    ),
                                    const SizedBox(width: 16),
                                    const Text("Admin Privileges", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _dark)),
                                  ],
                                ),
                                CupertinoSwitch(
                                  value: isAdmin,
                                  activeColor: _green,
                                  onChanged: (val) {
                                    setModalState(() => isAdmin = val);
                                    _toggleRole(user['id'], val ? 'admin' : 'user');
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 32),

                          // Action Buttons
                          if (user['email'] != null && user['email'].toString().trim().isNotEmpty)
                            _buildActionButton(
                              icon: Icons.mail_rounded,
                              label: "Send Email",
                              color: _blue,
                              onTap: () => _sendEmail(user['email'].toString().trim()),
                            ),
                          const SizedBox(height: 16),
                          _buildActionButton(
                            icon: Icons.delete_forever_rounded,
                            label: "Delete User Profile",
                            color: _red,
                            onTap: () {
                              _showDeleteConfirmation(context, user['id']);
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showDeleteConfirmation(BuildContext parentContext, String userId) {
    showCupertinoDialog(
      context: parentContext,
      builder: (BuildContext context) {
        return CupertinoAlertDialog(
          title: const Text("Delete User"),
          content: const Text("Are you sure you want to delete this user profile? This action cannot be undone."),
          actions: [
            CupertinoDialogAction(
              child: const Text("Cancel", style: TextStyle(color: _blue)),
              onPressed: () => Navigator.pop(context),
            ),
            CupertinoDialogAction(
              isDestructiveAction: true,
              onPressed: () {
                Navigator.pop(context); // Close dialog
                Navigator.pop(parentContext); // Close bottom sheet
                _deleteUser(userId);
              },
              child: const Text("Delete"),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value, {bool isLast = false}) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Colors.grey.shade400, size: 20),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey.shade500)),
              const SizedBox(height: 4),
              SizedBox(
                width: MediaQuery.of(context).size.width * 0.55,
                child: Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: _dark)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({required IconData icon, required String label, required Color color, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 10),
            Text(label, style: TextStyle(color: color, fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget _buildDivider() {
    return Divider(height: 1, indent: 56, endIndent: 20, color: Colors.grey.withOpacity(0.1));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(context, 'Directory'),

            // Search Bar (Matching favourite.dart)
            _buildSearchBar(),
            const SizedBox(height: 10),

            // User List
            Expanded(
              child: _isLoading
                  ? const Center(child: CupertinoActivityIndicator())
                  : _filteredUsers.isEmpty
                  ? Center(child: Text("No users found", style: TextStyle(color: Colors.grey.shade500, fontSize: 16, fontWeight: FontWeight.w500)))
                  : ListView.builder(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 40),
                physics: const BouncingScrollPhysics(),
                itemCount: _filteredUsers.length,
                itemBuilder: (context, index) {
                  final u = _filteredUsers[index];
                  final name = u['full_name'] ?? u['username'] ?? 'Unknown User';
                  final email = u['email'] ?? 'No email linked';

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: Colors.black.withOpacity(0.03), width: 1),
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 20, offset: const Offset(0, 8))],
                    ),
                    child: InkWell(
                      onTap: () => _showUserDetails(u),
                      borderRadius: BorderRadius.circular(24),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                        leading: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
                          ),
                          child: CircleAvatar(
                              radius: 24,
                              backgroundColor: Colors.white,
                              backgroundImage: u['avatar_url'] != null ? NetworkImage(u['avatar_url']) : null,
                              child: u['avatar_url'] == null ? const Icon(Icons.person, color: Colors.grey) : null
                          ),
                        ),
                        title: Text(name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: _dark, letterSpacing: -0.3), maxLines: 1, overflow: TextOverflow.ellipsis),
                        subtitle: Text(email, style: TextStyle(color: Colors.grey.shade500, fontSize: 13, fontWeight: FontWeight.w500), maxLines: 1, overflow: TextOverflow.ellipsis),
                        trailing: Icon(CupertinoIcons.chevron_right, size: 16, color: Colors.grey.shade300),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Exact Match to favourite.dart Search Bar
  Widget _buildSearchBar() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 16, offset: const Offset(0, 4))],
      ),
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: "Search users...",
          hintStyle: TextStyle(color: Colors.grey.shade400, fontWeight: FontWeight.w500),
          prefixIcon: Icon(Icons.search, color: Colors.grey.shade400),
          suffixIcon: _searchController.text.isNotEmpty
              ? GestureDetector(
              onTap: () {
                _searchController.clear();
                FocusScope.of(context).unfocus();
              },
              child: Icon(Icons.close, color: Colors.grey.shade400)
          )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.all(16),
        ),
      ),
    );
  }

  Widget _buildAppBar(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 10, 24, 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(padding: EdgeInsets.zero, alignment: Alignment.centerLeft, icon: const Icon(CupertinoIcons.back, color: _dark), onPressed: () => Navigator.pop(context)),
          Text(title, style: const TextStyle(color: _dark, fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: -0.5)),
          const SizedBox(width: 48),
        ],
      ),
    );
  }
}