import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:url_launcher/url_launcher.dart';

class DeveloperProfileScreen extends StatelessWidget {
  const DeveloperProfileScreen({super.key});

  // Color palette
  static const _bg = Color(0xFFF5F5F7);
  static const _surface = Colors.white;
  static const _dark = Color(0xFF151517);
  static const _green = Color(0xFF00bf63);
  static const _teal = Color(0xFF00C7BE);

  Future<void> _launchUrl(String url) async {
    final Uri uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      debugPrint('Could not launch $url');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(context, 'Developer'),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  children: [
                    const Spacer(flex: 2), // Dynamic spacing

                    _buildHeroSection(),

                    const Spacer(flex: 3), // Dynamic spacing

                    _buildSocialLinksCard(),

                    const Spacer(flex: 3), // Dynamic spacing

                    _buildDonateCard(),

                    const Spacer(flex: 4), // Pushes content slightly upwards for balance
                  ],
                ),
              ),
            ),
          ],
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

  Widget _buildHeroSection() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: [_green.withOpacity(0.6), _teal.withOpacity(0.6)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: _green.withOpacity(0.25),
                blurRadius: 24,
                offset: const Offset(0, 8),
              )
            ],
          ),
          child: CircleAvatar(
            radius: 55,
            backgroundColor: _surface,
            child: const Icon(Icons.person_rounded, size: 50, color: _dark),
          ),
        ),
        const SizedBox(height: 24),
        const Text(
          'Mohamed Aziz Heni',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w800,
            color: _dark,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Founder & Lead Developer',
          style: TextStyle(
            fontSize: 15,
            color: Colors.grey.shade600,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
      ],
    );
  }

  Widget _buildSocialLinksCard() {
    return _buildPremiumContainer(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          _buildSocialRow(Icons.language_rounded, 'Website', () => _launchUrl('https://mohamedazizheni.tn')),
          _buildDivider(),
          _buildSocialRow(Icons.data_object_rounded, 'GitHub', () => _launchUrl('https://github.com/HeniMohamedAziz')),
          _buildDivider(),
          _buildSocialRow(Icons.work_outline_rounded, 'LinkedIn', () => _launchUrl('https://www.linkedin.com/in/mohamed-aziz-heni/'), isLast: true),
        ],
      ),
    );
  }

  Widget _buildSocialRow(IconData icon, String label, VoidCallback onTap, {bool isLast = false}) {
    return InkWell(
      onTap: onTap,
      borderRadius: isLast
          ? const BorderRadius.vertical(bottom: Radius.circular(32))
          : (label == 'Website' ? const BorderRadius.vertical(top: Radius.circular(32)) : BorderRadius.zero),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: _green.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: _green, size: 20),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _dark),
              ),
            ),
            Icon(CupertinoIcons.chevron_right, size: 16, color: Colors.grey.shade400),
          ],
        ),
      ),
    );
  }

  Widget _buildDonateCard() {
    return GestureDetector(
      onTap: () => _launchUrl('https://github.com/HeniMohamedAziz/Nutribytes-v01'),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFFF2D55), Color(0xFFFF3B30)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(32),
          boxShadow: [
            BoxShadow(color: const Color(0xFFFF2D55).withOpacity(0.3), blurRadius: 24, offset: const Offset(0, 8)),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(CupertinoIcons.heart_fill, color: Colors.white, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Support the Project", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white)),
                  const SizedBox(height: 4),
                  Text("Star the repository on GitHub to support development.", style: TextStyle(fontSize: 13, color: Colors.white.withOpacity(0.8), fontWeight: FontWeight.w500)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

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