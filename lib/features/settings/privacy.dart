import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';

class PrivacyScreen extends StatefulWidget {
  const PrivacyScreen({super.key});

  @override
  State<PrivacyScreen> createState() => _PrivacyScreenState();
}

class _PrivacyScreenState extends State<PrivacyScreen> with SingleTickerProviderStateMixin {
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  // Color palette
  static const _bg = Color(0xFFF5F5F7);
  static const _surface = Colors.white;
  static const _dark = Color(0xFF151517);
  static const _green = Color(0xFF00bf63);
  static const _blue = Color(0xFF007AFF);
  static const _orange = Color(0xFFFF9500);
  static const _indigo = Color(0xFF5E5CE6);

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
              _buildAppBar(context, 'Legal'),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(24, 10, 24, 60),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 10),
                      const Text(
                        "Privacy Policy",
                        style: TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1.2,
                          color: _dark,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        "Last Updated: March 2026",
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade500,
                        ),
                      ),
                      const SizedBox(height: 40),

                      _buildPolicyCard(
                        icon: Icons.data_usage_rounded,
                        color: _blue,
                        title: "1. Data Collection",
                        content: "We collect minimal data necessary to provide the NutriBytes experience. This includes your scan history, favorites, and profile information (name, avatar). We do not sell your personal data to third parties.",
                      ),
                      const SizedBox(height: 20),

                      _buildPolicyCard(
                        icon: Icons.groups_rounded,
                        color: _orange,
                        title: "2. Community Contributions",
                        content: "When you add a product to the NutriBytes database, that nutritional information becomes public to help other users. Please ensure you do not include personal information in product names or descriptions.",
                      ),
                      const SizedBox(height: 20),

                      _buildPolicyCard(
                        icon: Icons.shield_rounded,
                        color: _green,
                        title: "3. Security",
                        content: "We use industry-standard encryption to protect your data in transit. Your passwords and sensitive information are hashed and stored securely via Supabase Authentication.",
                      ),
                      const SizedBox(height: 20),

                      _buildPolicyCard(
                        icon: Icons.gavel_rounded,
                        color: _indigo,
                        title: "4. Your Rights",
                        content: "You have the right to request the deletion of your account at any time. You can initiate an account deletion request by contacting our support team through the 'Talk to Us' section in the App Info menu.",
                      ),

                      const SizedBox(height: 60),
                      Center(
                        child: Text(
                          "NutriBytes Inc. © 2026",
                          style: TextStyle(
                              color: Colors.grey.shade400,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.2
                          ),
                        ),
                      ),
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

  // POLICY CARD

  Widget _buildPolicyCard({
    required IconData icon,
    required Color color,
    required String title,
    required String content,
  }) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: Colors.black.withOpacity(0.03), width: 1),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 32,
              offset: const Offset(0, 10)
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                    title,
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: _dark,
                        letterSpacing: -0.5
                    )
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            content,
            style: TextStyle(
                fontSize: 14,
                height: 1.6,
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w500
            ),
          ),
        ],
      ),
    );
  }
}