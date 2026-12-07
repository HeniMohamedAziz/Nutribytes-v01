import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:nutribytev01/supabase/supabase_init.dart';

import 'package:nutribytev01/features/admin/verification.dart';
import 'package:nutribytev01/features/admin/reports.dart';
import 'package:nutribytev01/features/admin/users.dart';
import 'package:nutribytev01/features/admin/all_products.dart';
import 'package:nutribytev01/features/admin/categories.dart';
import 'package:nutribytev01/features/admin/insights.dart';
import 'package:nutribytev01/features/admin/analytics.dart';

// CONSTANTS
const _ink    = Color(0xFF1C1C1E);
const _bg     = Color(0xFFF2F2F7);
const _card   = Colors.white;
const _muted  = Color(0xFF8E8E93);
const _green  = Color(0xFF00C46A);
const _blue   = Color(0xFF007AFF);
const _orange = Color(0xFFFF9500);
const _red    = Color(0xFFFF3B30);
const _purple = Color(0xFF5856D6);
const _pink   = Color(0xFFFF2D55);
const _teal   = Color(0xFF00C7BE);
const _dark   = Color(0xFF1C1C1E);

// SCREEN
class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  final _supabase = SupabaseManager().client;

  // Stats
  int _totalUsers        = 0;
  int _totalProducts     = 0;
  int _scansToday        = 0;
  int _verifiedProducts  = 0;
  int _unverifiedCount   = 0;
  int _pendingReports    = 0;
  double _avgScore       = 0.0;

  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  // DATA
  Future<void> _loadStats() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      final now        = DateTime.now();
      final todayStart = DateTime(now.year, now.month, now.day).toIso8601String();

      // All count queries fire simultaneously
      final countResults = await Future.wait([
        _supabase.from('profiles').select('id').count(),                                  // 0
        _supabase.from('products').select('id').count(),                                  // 1
        _supabase.from('scan_history').select('id').gte('scanned_at', todayStart).count(), // 2
        _supabase.from('products').select('id').eq('is_verified', true).count(),           // 3
        _supabase.from('products').select('id').eq('is_verified', false).count(),          // 4
        _supabase.from('product_reports').select('id').eq('status', 'pending').count(),    // 5
      ]);

      // Avg score is a data query - separate Future.wait group
      final dataResults = await Future.wait([
        _supabase.from('products').select('nutribytes_score').not('nutribytes_score', 'is', null),
      ]);

      final scoreRows = List<Map<String, dynamic>>.from(dataResults[0]);
      double scoreSum = 0;
      for (final r in scoreRows) {
        scoreSum += (r['nutribytes_score'] as num).toDouble();
      }
      final avg = scoreRows.isNotEmpty ? scoreSum / scoreRows.length : 0.0;

      if (mounted) {
        setState(() {
          _totalUsers       = countResults[0].count;
          _totalProducts    = countResults[1].count;
          _scansToday       = countResults[2].count;
          _verifiedProducts = countResults[3].count;
          _unverifiedCount  = countResults[4].count;
          _pendingReports   = countResults[5].count;
          _avgScore         = avg;
          _isLoading        = false;
        });
      }
    } catch (e) {
      debugPrint('Admin stats error: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _navigate(Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen))
        .then((_) => _loadStats());
  }

  // BUILD
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _loadStats,
                color: _green,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
                  child: _isLoading
                      ? const SizedBox(
                    height: 400,
                    child: Center(child: CupertinoActivityIndicator(radius: 14)),
                  )
                      : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildOverviewCard(),
                      const SizedBox(height: 24),
                      _buildSectionLabel('Needs attention', color: _red, dot: true),
                      const SizedBox(height: 10),
                      _buildUrgentRow(),
                      const SizedBox(height: 24),
                      _buildSectionLabel('Control panel'),
                      const SizedBox(height: 10),
                      _buildControlGrid(),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // APP BAR
  Widget _buildAppBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 10, 4, 6),
      child: Row(
        children: [
          IconButton(
            padding: EdgeInsets.zero,
            alignment: Alignment.centerLeft,
            icon: const Icon(CupertinoIcons.back, color: _ink, size: 28),
            onPressed: () => Navigator.pop(context),
          ),
          const Expanded(
            child: Text(
              'Admin',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: _ink, letterSpacing: -0.5),
            ),
          ),
          IconButton(
            padding: EdgeInsets.zero,
            alignment: Alignment.centerRight,
            icon: const Icon(Icons.refresh_rounded, color: _ink, size: 28),
            onPressed: _loadStats,
          ),
        ],
      ),
    );
  }

  // OVERVIEW CARD
  Widget _buildOverviewCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _dark,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.18), blurRadius: 24, offset: const Offset(0, 8)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'PLATFORM OVERVIEW',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0x66FFFFFF), letterSpacing: 0.8),
          ),
          const SizedBox(height: 16),

          // Big two
          Row(
            children: [
              Expanded(child: _darkStat(_totalUsers.toString(), 'Total users')),
              Container(width: 0.5, height: 40, color: Colors.white.withOpacity(0.1)),
              Expanded(child: _darkStat(_totalProducts.toString(), 'Products')),
            ],
          ),

          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Container(height: 0.5, color: Colors.white.withOpacity(0.1)),
          ),

          // Three mini chips
          Row(
            children: [
              Expanded(child: _darkChip(_scansToday.toString(), 'Scans today', _orange)),
              const SizedBox(width: 8),
              Expanded(child: _darkChip(_verifiedProducts.toString(), 'Verified', _green)),
              const SizedBox(width: 8),
              Expanded(child: _darkChip(_avgScore.toStringAsFixed(1), 'Avg score', _blue)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _darkStat(String value, String label) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: Colors.white, letterSpacing: -0.5)),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(fontSize: 11, color: Color(0x66FFFFFF))),
      ],
    );
  }

  Widget _darkChip(String value, String label, Color accent) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.07),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: accent, letterSpacing: -0.3)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontSize: 10, color: Color(0x55FFFFFF))),
        ],
      ),
    );
  }

  // SECTION LABEL
  Widget _buildSectionLabel(String text, {Color? color, bool dot = false}) {
    return Row(
      children: [
        if (dot) ...[
          Container(width: 6, height: 6, decoration: BoxDecoration(color: color ?? _muted, shape: BoxShape.circle)),
          const SizedBox(width: 6),
        ],
        Text(
          text,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: color ?? _muted,
            letterSpacing: -0.1,
          ),
        ),
      ],
    );
  }

  // URGENT ROW
  Widget _buildUrgentRow() {
    return Column(
      children: [
        _UrgentCard(
          icon: Icons.flag_rounded,
          iconBg: const Color(0xFFFFF0EE),
          iconColor: _red,
          title: 'Reports',
          subtitle: 'Review user-submitted flags',
          badge: _pendingReports,
          badgeColor: _red,
          onTap: () => _navigate(const ProductReportsScreen()),
        ),
        const SizedBox(height: 10),
        _UrgentCard(
          icon: Icons.check_circle_outline_rounded,
          iconBg: const Color(0xFFFFF8EE),
          iconColor: _orange,
          title: 'Verify products',
          subtitle: 'User-submitted products pending',
          badge: _unverifiedCount,
          badgeColor: _orange,
          onTap: () => _navigate(const ProductVerificationScreen()),
        ),
      ],
    );
  }

  // CONTROL GRID
  Widget _buildControlGrid() {
    return Column(
      children: [
        // 2-column grid for passive tools
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 1.2,
          children: [
            _GridCard(icon: Icons.people_rounded,    iconBg: const Color(0xFFE8F4FF), iconColor: _blue,   title: 'Users',      subtitle: 'Manage roles',  onTap: () => _navigate(const UserManagementScreen())),
            _GridCard(icon: Icons.inventory_2_rounded, iconBg: const Color(0xFFE8FFF1), iconColor: _green,  title: 'Database',   subtitle: 'All products',  onTap: () => _navigate(const AllProductsScreen())),
            _GridCard(icon: Icons.folder_rounded,    iconBg: const Color(0xFFF0EFFF), iconColor: _purple, title: 'Categories', subtitle: 'Manage tags',   onTap: () => _navigate(const CategoriesManagementScreen())),
            _GridCard(icon: Icons.lightbulb_rounded, iconBg: const Color(0xFFE5FAFA), iconColor: _teal,   title: 'Insights',   subtitle: 'App facts',     onTap: () => _navigate(const AppInsightsScreen())),
          ],
        ),
        const SizedBox(height: 10),

        // Analytics - full width, dark
        GestureDetector(
          onTap: () => _navigate(const AnalyticsScreen()),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: _dark,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                Container(
                  width: 40, height: 40,
                  decoration: BoxDecoration(
                    color: _pink.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.bar_chart_rounded, color: _pink, size: 20),
                ),
                const SizedBox(width: 14),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Analytics', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white)),
                    SizedBox(height: 2),
                    Text('Deep platform stats', style: TextStyle(fontSize: 12, color: Color(0x66FFFFFF))),
                  ],
                ),
                const Spacer(),
                const Icon(Icons.chevron_right_rounded, color: Color(0x33FFFFFF), size: 20),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// URGENT CARD
class _UrgentCard extends StatelessWidget {
  final IconData icon;
  final Color iconBg, iconColor, badgeColor;
  final String title, subtitle;
  final int badge;
  final VoidCallback onTap;

  const _UrgentCard({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.badgeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: badgeColor.withOpacity(badge > 0 ? 0.15 : 0.0)),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 12, offset: const Offset(0, 4))],
        ),
        child: Row(
          children: [
            Container(
              width: 46, height: 46,
              decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(14)),
              child: Icon(icon, color: iconColor, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: _ink)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: const TextStyle(fontSize: 12, color: _muted)),
                ],
              ),
            ),
            if (badge > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(color: badgeColor, borderRadius: BorderRadius.circular(10)),
                child: Text(badge.toString(), style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700)),
              )
            else
              const Icon(Icons.chevron_right_rounded, color: _muted, size: 20),
          ],
        ),
      ),
    );
  }
}

// GRID CARD
class _GridCard extends StatelessWidget {
  final IconData icon;
  final Color iconBg, iconColor;
  final String title, subtitle;
  final VoidCallback onTap;

  const _GridCard({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 12, offset: const Offset(0, 4))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 38, height: 38,
              decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(11)),
              child: Icon(icon, color: iconColor, size: 18),
            ),
            const Spacer(),
            Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: _ink)),
            const SizedBox(height: 2),
            Text(subtitle, style: const TextStyle(fontSize: 11, color: _muted)),
          ],
        ),
      ),
    );
  }
}