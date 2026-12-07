import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:nutribytev01/features/settings/dev_profile.dart';
import 'package:nutribytev01/features/settings/support.dart';

class InfoScreen extends StatefulWidget {
  const InfoScreen({super.key});

  @override
  State<InfoScreen> createState() => _InfoScreenState();
}

class _InfoScreenState extends State<InfoScreen> with SingleTickerProviderStateMixin {
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  // Color palette
  static const _bg = Color(0xFFF5F5F7);
  static const _surface = Colors.white;
  static const _dark = Color(0xFF1C1C1E);
  static const _green = Color(0xFF00bf63);
  static const _blue = Color(0xFF007AFF);
  static const _teal = Color(0xFF00C7BE);
  static const _orange = Color(0xFFFF9500);
  static const _red = Color(0xFFFF3B30);

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOutExpo,
    );

    // Start animation immediately since there's no data to load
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
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverSafeArea(
              bottom: false,
              sliver: SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
                sliver: SliverToBoxAdapter(child: _buildHeader()),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 40),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  const SizedBox(height: 20),

                  // 1. COMPACT HERO
                  _buildCompactHeroCard(),
                  const SizedBox(height: 44),

                  // 2. THE SCORE EXPLANATION
                  _buildSectionHeader("The NutriBytes Score", Icons.analytics_outlined, _green),
                  const SizedBox(height: 16),
                  _buildScoreExplanationCard(),
                  const SizedBox(height: 44),

                  // 3. PILLARS
                  _buildSectionHeader("Nutritional Pillars", Icons.balance_rounded, _teal),
                  const SizedBox(height: 16),
                  _buildPillarsSection(),
                  const SizedBox(height: 44),

                  // 4. TIERS
                  _buildSectionHeader("Score Tiers", Icons.sort_rounded, _orange),
                  const SizedBox(height: 16),
                  _buildTiersList(),
                  const SizedBox(height: 44),

                  // 5. DATA SOURCES
                  _buildSectionHeader("Data Sources", Icons.verified_user_outlined, _blue),
                  const SizedBox(height: 16),
                  _buildDataSourceCard(),
                  const SizedBox(height: 44),

                  // 6. COMMUNITY & SUPPORT
                  _buildSectionHeader("Shape NutriBytes", Icons.favorite_rounded, _red),
                  const SizedBox(height: 16),
                  _buildCommunitySupportCard(),
                  const SizedBox(height: 56),

                  // 7. FOOTER
                  _buildDevFooter(),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // NEW HEADER

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        IconButton(
          padding: EdgeInsets.zero,
          alignment: Alignment.centerLeft,
          icon: const Icon(CupertinoIcons.back, color: _dark),
          onPressed: () => Navigator.pop(context),
        ),
        const Text(
          "Info",
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
            color: _dark,
          ),
        ),
        const SizedBox(width: 48), // Increased slightly to balance the new IconButton size
      ],
    );
  }

  // SECTION HEADER

  Widget _buildSectionHeader(String title, IconData icon, Color color) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, size: 20, color: color),
        ),
        const SizedBox(width: 14),
        Text(
          title,
          style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              color: _dark),
        ),
      ],
    );
  }

  // COMPACT HERO CARD

  Widget _buildCompactHeroCard() {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF141416), Color(0xFF1C1C1E), Color(0xFF2C2C2E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.22),
              blurRadius: 30,
              offset: const Offset(0, 14)),
          BoxShadow(
              color: _green.withOpacity(0.12),
              blurRadius: 40,
              offset: const Offset(0, 20)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            // Noise overlay
            Positioned.fill(
              child: Opacity(
                opacity: 0.03,
                child: Image.network(
                  'https://www.transparenttextures.com/patterns/subtle-dots.png',
                  repeat: ImageRepeat.repeat,
                  errorBuilder: (_, __, ___) => const SizedBox(),
                ),
              ),
            ),
            // Green glow orb
            Positioned(
              right: -30,
              top: -30,
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      _green.withOpacity(0.2),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            // Content
            Padding(
              padding: const EdgeInsets.all(22),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _green.withOpacity(0.15),
                      shape: BoxShape.circle,
                      border: Border.all(color: _green.withOpacity(0.3)),
                    ),
                    child: const Icon(Icons.bolt_rounded, color: _green, size: 24),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "Fuel, not just Food.",
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.5),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          "Stop guessing. We analyze macro efficiency and penalize dirty ingredients so you only put the best into your body.",
                          style: TextStyle(
                              color: Colors.white.withOpacity(0.6),
                              fontSize: 13,
                              height: 1.4,
                              fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // SCORE EXPLANATION

  Widget _buildScoreExplanationCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
              color: const Color(0xFF1D1D35).withOpacity(0.06),
              blurRadius: 24,
              offset: const Offset(0, 8)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text("Algorithm",
                  style: TextStyle(
                      color: Colors.grey.shade400,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2)),
              const Spacer(),
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _dark.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text("0 — 10",
                    style: TextStyle(
                        color: _dark,
                        fontWeight: FontWeight.w800,
                        fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(height: 22),
          _buildAlgoRow(Icons.flag_circle_rounded, "Baseline",
              "Every product starts at neutral.", "Base", Colors.grey.shade400),
          _buildAlgoRow(Icons.fitness_center_rounded, "Protein Efficiency",
              "High protein-to-calorie ratio.", "Bonus", _green),
          _buildAlgoRow(Icons.fastfood_rounded, "Dirty Fuel",
              "Saturated fats & excess sugars.", "Penalty", _red),
          _buildAlgoRow(Icons.eco_rounded, "Clean Elements",
              "Fiber, vitamins & minerals.", "Bonus", _teal,
              isLast: true),
          const SizedBox(height: 20),
          // Gatekeeper banner
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  _green.withOpacity(0.08),
                  _teal.withOpacity(0.08),
                ],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _green.withOpacity(0.15)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.shield_rounded, color: _green, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    "Missing critical data (Calories, Protein, Sugar, or Fat)? Score becomes N/A to protect you from inaccurate results.",
                    style: TextStyle(
                        color: Colors.grey.shade700,
                        fontSize: 12,
                        height: 1.5,
                        fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAlgoRow(
      IconData icon, String title, String sub, String tag, Color color,
      {bool isLast = false}) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 18),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: _dark)),
                    const SizedBox(height: 2),
                    Text(sub,
                        style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade500)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Text(tag,
                    style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w800,
                        fontSize: 11)),
              ),
            ],
          ),
        ),
        if (!isLast)
          Divider(height: 1, color: Colors.grey.withOpacity(0.07)),
      ],
    );
  }

  // PILLARS

  Widget _buildPillarsSection() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
            child: _buildPillarColumn("We Reward", _green,
                Icons.check_circle_rounded,
                ["High Protein", "Dietary Fiber", "Vitamins", "Essential Minerals"])),
        const SizedBox(width: 14),
        Expanded(
            child: _buildPillarColumn("We Penalize", _red,
                Icons.cancel_rounded,
                ["Sugar", "Saturated Fats", "Empty Calories", "Trans Fats"])),
      ],
    );
  }

  Widget _buildPillarColumn(
      String title, Color color, IconData icon, List<String> items) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: color.withOpacity(0.15)),
        boxShadow: [
          BoxShadow(
              color: color.withOpacity(0.07),
              blurRadius: 18,
              offset: const Offset(0, 6))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: color, size: 15),
                const SizedBox(width: 6),
                Text(title,
                    style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w800,
                        fontSize: 13)),
              ],
            ),
          ),
          const SizedBox(height: 18),
          ...items.map((item) => Padding(
            padding: const EdgeInsets.only(bottom: 11),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                      color: color.withOpacity(0.4),
                      shape: BoxShape.circle),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(item,
                      style: const TextStyle(
                          fontSize: 13,
                          color: _dark,
                          fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          )),
        ],
      ),
    );
  }

  // TIERS

  Widget _buildTiersList() {
    return Row(
      children: [
        Expanded(
            child: _buildTierCard("7.0+", "BUY", "Elite Fuel", const Color(0xFF34C759))),
        const SizedBox(width: 10),
        Expanded(
            child: _buildTierCard("4.0–6.9", "OKAY", "Average", _orange)),
        const SizedBox(width: 10),
        Expanded(
            child: _buildTierCard("< 4.0", "AVOID", "Dirty Fuel", _red)),
      ],
    );
  }

  Widget _buildTierCard(String range, String verdict, String label, Color color) {
    final isTop = verdict == "BUY";
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 10),
      decoration: BoxDecoration(
        color: isTop ? color : _surface,
        borderRadius: BorderRadius.circular(22),
        border: isTop ? null : Border.all(color: color.withOpacity(0.2), width: 1.5),
        gradient: isTop
            ? LinearGradient(
          colors: [color, color.withOpacity(0.75)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        )
            : null,
        boxShadow: [
          BoxShadow(
              color: color.withOpacity(isTop ? 0.3 : 0.1),
              blurRadius: isTop ? 20 : 10,
              offset: const Offset(0, 6))
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              color: isTop
                  ? Colors.white.withOpacity(0.2)
                  : color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              verdict,
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  color: isTop ? Colors.white : color),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            range,
            style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: isTop ? Colors.white : _dark),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: isTop
                    ? Colors.white.withOpacity(0.7)
                    : Colors.grey.shade500),
          ),
        ],
      ),
    );
  }

  // DATA SOURCE

  Widget _buildDataSourceCard() {
    return Container(
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
              color: const Color(0xFF1D1D35).withOpacity(0.06),
              blurRadius: 24,
              offset: const Offset(0, 8)),
        ],
      ),
      child: Column(
        children: [
          _buildDataRow(
            Icons.verified_rounded,
            _blue,
            "Verified Database",
            "Products with the blue check are audited by the NutriBytes moderation team.",
          ),
          Divider(
              height: 1,
              indent: 72,
              endIndent: 24,
              color: Colors.grey.withOpacity(0.07)),
          _buildDataRow(
            Icons.groups_rounded,
            _orange,
            "Community Contributions",
            "You can add missing products. Community data relies on user accuracy.",
          ),
        ],
      ),
    );
  }

  Widget _buildDataRow(
      IconData icon, Color color, String title, String body) {
    return Padding(
      padding: const EdgeInsets.all(22),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: _dark)),
                const SizedBox(height: 5),
                Text(body,
                    style: TextStyle(
                        color: Colors.grey.shade500,
                        fontSize: 13,
                        height: 1.5)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // COMMUNITY & SUPPORT

  Widget _buildCommunitySupportCard() {
    return Container(
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: _red.withOpacity(0.1)),
        boxShadow: [
          BoxShadow(
              color: _red.withOpacity(0.05),
              blurRadius: 24,
              offset: const Offset(0, 8)),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SupportScreen())),
          borderRadius: BorderRadius.circular(26),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _red.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(CupertinoIcons.chat_bubble_2_fill, color: _red, size: 24),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Talk to Us",
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: _dark),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "Report bugs, request features, report bad data, or ask for account deletion.",
                        style: TextStyle(fontSize: 13, color: Colors.grey.shade600, height: 1.4),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Icon(Icons.arrow_forward_ios_rounded, size: 16, color: Colors.grey.shade400),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // FOOTER

  Widget _buildDevFooter() {
    return Center(
      child: Column(
        children: [
          Text(
            "DESIGNED & DEVELOPED BY",
            style: TextStyle(
                color: Colors.grey.shade400,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.4),
          ),
          const SizedBox(height: 14),
          GestureDetector(
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const DeveloperProfileScreen())),
            child: Container(
              padding:
              const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
              decoration: BoxDecoration(
                color: _surface,
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withOpacity(0.07),
                      blurRadius: 20,
                      offset: const Offset(0, 6)),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF1C1C1E), Color(0xFF3A3A3C)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: const Icon(Icons.code_rounded,
                        size: 15, color: Colors.white),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    "Mohamed Aziz Heni",
                    style: TextStyle(
                        color: _dark,
                        fontWeight: FontWeight.w700,
                        fontSize: 14),
                  ),
                  const SizedBox(width: 10),
                  Icon(CupertinoIcons.chevron_right,
                      size: 13, color: Colors.grey.shade50),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}