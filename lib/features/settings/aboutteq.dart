import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:nutribytev01/features/settings/support.dart'; // Ensure this points to your support screen

class AboutTeqScreen extends StatefulWidget {
  const AboutTeqScreen({super.key});

  @override
  State<AboutTeqScreen> createState() => _AboutTeqScreenState();
}

class _AboutTeqScreenState extends State<AboutTeqScreen> with SingleTickerProviderStateMixin {
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  // Color palette
  static const _bg = Color(0xFFF5F5F7);
  static const _surface = Colors.white;
  static const _dark = Color(0xFF151517);
  static const _green = Color(0xFF00bf63);
  static const _blue = Color(0xFF007AFF);
  static const _orange = Color(0xFFFF9500);
  static const _red = Color(0xFFFF3B30);

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 1000),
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
    _fadeController.dispose();
    super.dispose();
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
              _buildAppBar(context, 'App Info'),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 60), // Balanced bottom padding
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 1. VERSION & SYSTEM STATUS
                      _buildSectionHeader("System Status"),
                      const SizedBox(height: 16),
                      _buildStatusCard(),
                      const SizedBox(height: 48),

                      // 2. COMMUNITY & FEEDBACK
                      _buildSectionHeader("Help Us Improve"),
                      const SizedBox(height: 16),
                      _buildFeedbackCard(context),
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

  // CUSTOM APP BAR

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

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w800,
        color: _dark,
        letterSpacing: -0.5,
      ),
    );
  }

  // STATUS & VERSION

  Widget _buildStatusCard() {
    return _buildPremiumContainer(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          _buildInfoRow(Icons.info_outline_rounded, _blue, "Current Version", "1.0.0"),
          _buildDivider(),
          _buildInfoRow(Icons.update_rounded, _orange, "Latest Update", "March 2026"),
          _buildDivider(),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: _green.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.cloud_done_rounded, color: _green, size: 20),
                ),
                const SizedBox(width: 16),
                const Expanded(
                  child: Text("System Status", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _dark)),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: _green.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(width: 6, height: 6, decoration: const BoxDecoration(color: _green, shape: BoxShape.circle)),
                      const SizedBox(width: 6),
                      const Text("Operational", style: TextStyle(color: _green, fontWeight: FontWeight.w800, fontSize: 11, letterSpacing: 0.5)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, Color color, String label, String value) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _dark)),
          ),
          Text(value, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.grey.shade500)),
        ],
      ),
    );
  }

  // FEEDBACK & REPORTING

  Widget _buildFeedbackCard(BuildContext context) {
    return _buildPremiumContainer(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          _buildActionRow(
            Icons.bug_report_rounded,
            _red,
            "Report a Bug",
            "Found an issue? Let us know.",
                () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SupportScreen())),
          ),
          _buildDivider(),
          _buildActionRow(
            Icons.lightbulb_rounded,
            _orange,
            "Suggest a Feature",
            "Have an idea? We're listening.",
                () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SupportScreen())),
          ),
        ],
      ),
    );
  }

  Widget _buildActionRow(IconData icon, Color color, String title, String subtitle, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(32),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: _dark)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: TextStyle(fontSize: 13, color: Colors.grey.shade500, fontWeight: FontWeight.w500)),
                ],
              ),
            ),
            Icon(CupertinoIcons.chevron_right, size: 16, color: Colors.grey.shade300),
          ],
        ),
      ),
    );
  }

  // UTILS

  Widget _buildPremiumContainer({required Widget child, EdgeInsetsGeometry padding = const EdgeInsets.all(24)}) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: Colors.black.withOpacity(0.03), width: 1),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 32, offset: const Offset(0, 10)),
        ],
      ),
      child: child,
    );
  }

  Widget _buildDivider() {
    return Divider(height: 1, indent: 64, endIndent: 20, color: Colors.grey.withOpacity(0.1));
  }
}