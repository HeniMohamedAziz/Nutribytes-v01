import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:nutribytev01/supabase/supabase_init.dart';

class SupportScreen extends StatefulWidget {
  const SupportScreen({super.key});

  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen> with SingleTickerProviderStateMixin {
  final _supabase = SupabaseManager().client;
  final _messageController = TextEditingController();
  final _subjectController = TextEditingController();

  String _selectedCategory = 'General Inquiry';
  bool _isSending = false;

  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  // Color palette
  static const _bg = Color(0xFFF5F5F7);
  static const _surface = Colors.white;
  static const _dark = Color(0xFF151517);
  static const _green = Color(0xFF00bf63);

  final List<String> _categories = [
    'General Inquiry',
    'Bug Report',
    'Profile Deletion',
    'Inaccurate Nutrition Info',
    'Feature Request'
  ];

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOutCubic,
    );
    _fadeController.forward();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _subjectController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  Future<void> _submitTicket() async {
    if (_messageController.text.trim().isEmpty || _subjectController.text.trim().isEmpty) {
      _showToast("Please fill in all fields", isError: true);
      return;
    }

    setState(() => _isSending = true);

    try {
      final userId = _supabase.auth.currentUser!.id;

      await _supabase.from('support_tickets').insert({
        'user_id': userId,
        'subject': _subjectController.text.trim(),
        'category': _selectedCategory,
        'message': _messageController.text.trim(),
      });

      if (mounted) {
        _showToast("Ticket sent! We'll get back to you soon.", isError: false);
        Navigator.pop(context);
      }
    } catch (e) {
      _showToast("Error sending ticket. Try again later.", isError: true);
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  void _showToast(String msg, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(fontWeight: FontWeight.w600)),
        backgroundColor: isError ? const Color(0xFFFF3B30) : _green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(20),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Column(
            children: [
              _buildAppBar(context, 'Support'),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 60),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "How can we help?",
                        style: TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1.2,
                          color: _dark,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        "Report an issue, request a feature, or ask us anything. We're here for you.",
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 14,
                          height: 1.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 40),

                      // Form card
                      Container(
                        decoration: BoxDecoration(
                          color: _surface,
                          borderRadius: BorderRadius.circular(32),
                          border: Border.all(color: Colors.black.withOpacity(0.03), width: 1),
                          boxShadow: [
                            BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 32, offset: const Offset(0, 10)),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildInputGroup("Category", _buildDropdown()),
                            _buildInputGroup("Subject", _buildTextField(_subjectController, "What is this about?", 1)),
                            _buildInputGroup("Message", _buildTextField(_messageController, "Describe your issue in detail...", 6), isLast: true),
                            const SizedBox(height: 8),
                          ],
                        ),
                      ),

                      const SizedBox(height: 40),
                      _buildSubmitButton(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // WIDGETS

  Widget _buildAppBar(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 10, 24, 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            padding: EdgeInsets.zero,
            alignment: Alignment.centerLeft,
            icon: const Icon(CupertinoIcons.back, color: _dark),
            onPressed: () => Navigator.pop(context),
          ),
          Text(
            title,
            style: const TextStyle(
              color: _dark,
              fontSize: 18,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(width: 48), // Balance the back button
        ],
      ),
    );
  }

  Widget _buildInputGroup(String label, Widget child, {bool isLast = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 24, top: 24, right: 24),
          child: Text(
            label.toUpperCase(),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.5,
              color: Colors.grey.shade400,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 16),
          child: child,
        ),
        if (!isLast) Divider(height: 1, color: Colors.black.withOpacity(0.04), indent: 24, endIndent: 24),
      ],
    );
  }

  Widget _buildDropdown() {
    return DropdownButtonHideUnderline(
      child: DropdownButton<String>(
        value: _selectedCategory,
        isExpanded: true,
        icon: Icon(CupertinoIcons.chevron_down, color: Colors.grey.shade400, size: 18),
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: _dark),
        items: _categories.map((String val) {
          return DropdownMenuItem<String>(value: val, child: Text(val));
        }).toList(),
        onChanged: (newValue) => setState(() => _selectedCategory = newValue!),
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String hint, int maxLines) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: _dark),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: Colors.grey.shade300, fontSize: 15, fontWeight: FontWeight.w500),
        border: InputBorder.none,
        isDense: true,
        contentPadding: EdgeInsets.zero,
      ),
    );
  }

  Widget _buildSubmitButton() {
    return GestureDetector(
      onTap: _isSending ? null : _submitTicket,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: double.infinity,
        height: 60,
        decoration: BoxDecoration(
          color: _isSending ? Colors.grey.shade300 : _green,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            if (!_isSending)
              BoxShadow(color: _green.withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 8))
          ],
        ),
        child: Center(
          child: _isSending
              ? const CupertinoActivityIndicator(color: Colors.white)
              : const Text(
            "Send Ticket",
            style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800, letterSpacing: 0.5),
          ),
        ),
      ),
    );
  }
}