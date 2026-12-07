import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:nutribytev01/supabase/supabase_init.dart';

// COLOR PALETTE
const _green = Color(0xFF00C46A);
const _red = Color(0xFFFF3B30);
const _orange = Color(0xFFFF9500);
const _blue = Color(0xFF007AFF);
const _purple = Color(0xFF5856D6);
const _bg = Color(0xFFF2F2F7);
const _card = Colors.white;
const _ink = Color(0xFF1C1C1E);
const _muted = Color(0xFF8E8E93);

// DATA MODELS
class AnalyticsData {
  // Platform totals
  final int totalScans;
  final int totalProducts;
  final int totalUsers;
  final int totalReports;
  final int totalFavorites;

  // Product breakdown
  final int brandedProducts;
  final int genericProducts;
  final int verifiedProducts;
  final int unverifiedProducts;

  // Score distribution
  final int scoreBuy;     // >= 7
  final int scoreOk;      // 4-6.9
  final int scoreAvoid;   // < 4

  // Scan trend (last 7 days label → count)
  final List<_DayCount> scanTrend;

  // Top scanned products
  final List<_RankedProduct> topScanned;

  // Most reported products
  final List<_RankedProduct> mostReported;

  // Report status breakdown
  final int reportsPending;
  final int reportsResolved;
  final int reportsDismissed;

  // Top categories
  final List<_CategoryStat> topCategories;

  // Avg score across all products
  final double avgScore;

  // Products added per source
  final int sourceNutribytes;
  final int sourceOther;

  const AnalyticsData({
    required this.totalScans,
    required this.totalProducts,
    required this.totalUsers,
    required this.totalReports,
    required this.totalFavorites,
    required this.brandedProducts,
    required this.genericProducts,
    required this.verifiedProducts,
    required this.unverifiedProducts,
    required this.scoreBuy,
    required this.scoreOk,
    required this.scoreAvoid,
    required this.scanTrend,
    required this.topScanned,
    required this.mostReported,
    required this.reportsPending,
    required this.reportsResolved,
    required this.reportsDismissed,
    required this.topCategories,
    required this.avgScore,
    required this.sourceNutribytes,
    required this.sourceOther,
  });
}

class _DayCount {
  final String label;
  final int count;
  const _DayCount(this.label, this.count);
}

class _RankedProduct {
  final String name;
  final String? brand;
  final int count;
  final double? score;
  const _RankedProduct(this.name, this.brand, this.count, this.score);
}

class _CategoryStat {
  final String name;
  final String icon;
  final int count;
  const _CategoryStat(this.name, this.icon, this.count);
}

// MAIN SCREEN
class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen>
    with SingleTickerProviderStateMixin {
  final _supabase = SupabaseManager().client;
  AnalyticsData? _data;
  bool _isLoading = true;
  String? _error;

  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _loadData();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  // DATA LOADING
  Future<void> _loadData() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final now = DateTime.now();
      final sevenDaysAgo = now.subtract(const Duration(days: 7));

      // COUNT queries - all return PostgrestCountResponse
      final countResults = await Future.wait([
        _supabase.from('scan_history').select('id').count(),            // 0
        _supabase.from('products').select('id').count(),                // 1
        _supabase.from('profiles').select('id').count(),                // 2
        _supabase.from('product_reports').select('id').count(),         // 3
        _supabase.from('favorites').select('id').count(),               // 4
        _supabase.from('products').select('id')
            .eq('product_type', 'branded').count(),                     // 5
        _supabase.from('products').select('id')
            .eq('product_type', 'generic').count(),                     // 6
        _supabase.from('products').select('id')
            .eq('is_verified', true).count(),                           // 7
      ]);

      final totalScans     = countResults[0].count;
      final totalProducts  = countResults[1].count;
      final totalUsers     = countResults[2].count;
      final totalReports   = countResults[3].count;
      final totalFavorites = countResults[4].count;
      final brandedCount   = countResults[5].count;
      final genericCount   = countResults[6].count;
      final verifiedCount  = countResults[7].count;

      // DATA queries - all return List<Map<String,dynamic>>
      final dataResults = await Future.wait([
        _supabase.from('products')
            .select('nutribytes_score')
            .not('nutribytes_score', 'is', null),                       // 0
        _supabase.from('scan_history')
            .select('scanned_at')
            .gte('scanned_at', sevenDaysAgo.toIso8601String()),         // 1
        _supabase.from('scan_history')
            .select('product_id, products(name, brand, nutribytes_score)')
            .order('scanned_at', ascending: false)
            .limit(200),                                                 // 2
        _supabase.from('product_reports').select('status'),             // 3
        _supabase.from('product_reports')
            .select('product_id, products(name, brand, nutribytes_score)'), // 4
        _supabase.from('products')
            .select('category_id, categories(name, icon)')
            .not('category_id', 'is', null),                            // 5
        _supabase.from('products').select('source'),                    // 6
      ]);

      // Score buckets
      final scoreRows = List<Map<String, dynamic>>.from(dataResults[0]);
      int scoreBuy = 0, scoreOk = 0, scoreAvoid = 0;
      double scoreSum = 0;
      for (final r in scoreRows) {
        final s = (r['nutribytes_score'] as num).toDouble();
        scoreSum += s;
        if (s >= 7.0) scoreBuy++;
        else if (s >= 4.0) scoreOk++;
        else scoreAvoid++;
      }
      final avgScore = scoreRows.isNotEmpty ? scoreSum / scoreRows.length : 0.0;

      // Scan trend last 7 days
      final scanRows = List<Map<String, dynamic>>.from(dataResults[1]);
      final Map<String, int> dayMap = {};
      for (int i = 6; i >= 0; i--) {
        final d = now.subtract(Duration(days: i));
        final key = '${d.month}/${d.day}';
        dayMap[key] = 0;
      }
      for (final r in scanRows) {
        final dt = DateTime.parse(r['scanned_at'].toString()).toLocal();
        final key = '${dt.month}/${dt.day}';
        if (dayMap.containsKey(key)) dayMap[key] = dayMap[key]! + 1;
      }
      final scanTrend = dayMap.entries
          .map((e) => _DayCount(e.key, e.value))
          .toList();

      // Top scanned
      final scanProductRows = List<Map<String, dynamic>>.from(dataResults[2]);
      final Map<String, Map<String, dynamic>> scanCounts = {};
      for (final r in scanProductRows) {
        final pid = r['product_id']?.toString() ?? '';
        if (pid.isEmpty) continue;
        if (!scanCounts.containsKey(pid)) {
          scanCounts[pid] = {'count': 0, 'data': r['products']};
        }
        scanCounts[pid]!['count'] = scanCounts[pid]!['count'] + 1;
      }
      final topScanned = scanCounts.entries
          .map((e) {
        final p = e.value['data'] as Map<String, dynamic>?;
        return _RankedProduct(
          p?['name'] ?? 'Unknown',
          p?['brand'],
          e.value['count'],
          (p?['nutribytes_score'] as num?)?.toDouble(),
        );
      })
          .toList()
        ..sort((a, b) => b.count.compareTo(a.count));

      // Reports by status
      final reportRows = List<Map<String, dynamic>>.from(dataResults[3]);
      int pending = 0, resolved = 0, dismissed = 0;
      for (final r in reportRows) {
        switch (r['status']) {
          case 'pending': pending++; break;
          case 'resolved': resolved++; break;
          case 'dismissed': dismissed++; break;
        }
      }

      // Most reported products
      final reportProductRows = List<Map<String, dynamic>>.from(dataResults[4]);
      final Map<String, Map<String, dynamic>> reportCounts = {};
      for (final r in reportProductRows) {
        final pid = r['product_id']?.toString() ?? '';
        if (pid.isEmpty) continue;
        if (!reportCounts.containsKey(pid)) {
          reportCounts[pid] = {'count': 0, 'data': r['products']};
        }
        reportCounts[pid]!['count'] = reportCounts[pid]!['count'] + 1;
      }
      final mostReported = reportCounts.entries
          .map((e) {
        final p = e.value['data'] as Map<String, dynamic>?;
        return _RankedProduct(
          p?['name'] ?? 'Unknown',
          p?['brand'],
          e.value['count'],
          (p?['nutribytes_score'] as num?)?.toDouble(),
        );
      })
          .toList()
        ..sort((a, b) => b.count.compareTo(a.count));

      // Top categories
      final catRows = List<Map<String, dynamic>>.from(dataResults[5]);
      final Map<String, Map<String, dynamic>> catCounts = {};
      for (final r in catRows) {
        final cat = r['categories'] as Map<String, dynamic>?;
        if (cat == null) continue;
        final name = cat['name'] as String? ?? 'Unknown';
        if (!catCounts.containsKey(name)) {
          catCounts[name] = {'count': 0, 'icon': cat['icon'] ?? '📦'};
        }
        catCounts[name]!['count'] = catCounts[name]!['count'] + 1;
      }
      final topCategories = catCounts.entries
          .map((e) => _CategoryStat(e.key, e.value['icon'], e.value['count']))
          .toList()
        ..sort((a, b) => b.count.compareTo(a.count));

      // Source breakdown
      final sourceRows = List<Map<String, dynamic>>.from(dataResults[6]);
      int srcNutribytes = 0, srcOther = 0;
      for (final r in sourceRows) {
        if (r['source'] == 'nutribytes') srcNutribytes++;
        else srcOther++;
      }

      final data = AnalyticsData(
        totalScans: totalScans,
        totalProducts: totalProducts,
        totalUsers: totalUsers,
        totalReports: totalReports,
        totalFavorites: totalFavorites,
        brandedProducts: brandedCount,
        genericProducts: genericCount,
        verifiedProducts: verifiedCount,
        unverifiedProducts: totalProducts - verifiedCount,
        scoreBuy: scoreBuy,
        scoreOk: scoreOk,
        scoreAvoid: scoreAvoid,
        scanTrend: scanTrend,
        topScanned: topScanned.take(5).toList(),
        mostReported: mostReported.take(5).toList(),
        reportsPending: pending,
        reportsResolved: resolved,
        reportsDismissed: dismissed,
        topCategories: topCategories.take(6).toList(),
        avgScore: avgScore,
        sourceNutribytes: srcNutribytes,
        sourceOther: srcOther,
      );

      if (mounted) {
        setState(() { _data = data; _isLoading = false; });
        _animController.forward();
      }
    } catch (e) {
      debugPrint('Analytics error: $e');
      if (mounted) setState(() { _error = e.toString(); _isLoading = false; });
    }
  }

  // BUILD
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          children: [
            _AppBar(onRefresh: _loadData),
            if (_isLoading)
              const Expanded(child: Center(child: CupertinoActivityIndicator(radius: 16)))
            else if (_error != null)
              Expanded(child: _ErrorView(message: _error!, onRetry: _loadData))
            else
              Expanded(
                child: FadeTransition(
                  opacity: _fadeAnim,
                  child: _buildBody(),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    final d = _data!;
    return CustomScrollView(
      physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
      slivers: [
        CupertinoSliverRefreshControl(onRefresh: _loadData),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          sliver: SliverList(
            delegate: SliverChildListDelegate([

              // SECTION: Platform Overview
              _SectionTitle('Platform overview'),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: _BigStatCard(label: 'Total scans', value: _fmt(d.totalScans), icon: Icons.qr_code_scanner_rounded, color: _green)),
                const SizedBox(width: 12),
                Expanded(child: _BigStatCard(label: 'Products', value: _fmt(d.totalProducts), icon: Icons.inventory_2_rounded, color: _blue)),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: _BigStatCard(label: 'Users', value: _fmt(d.totalUsers), icon: Icons.people_rounded, color: _purple)),
                const SizedBox(width: 12),
                Expanded(child: _BigStatCard(label: 'Favourites', value: _fmt(d.totalFavorites), icon: Icons.favorite_rounded, color: _red)),
              ]),
              const SizedBox(height: 12),
              _AvgScoreCard(score: d.avgScore),

              const SizedBox(height: 28),

              // SECTION: Scan Trend
              _SectionTitle('Scan activity — last 7 days'),
              const SizedBox(height: 12),
              _ScanTrendChart(data: d.scanTrend),

              const SizedBox(height: 28),

              // SECTION: Score Distribution
              _SectionTitle('NutriBytes score distribution'),
              const SizedBox(height: 12),
              _ScoreDistributionCard(
                buy: d.scoreBuy,
                ok: d.scoreOk,
                avoid: d.scoreAvoid,
              ),

              const SizedBox(height: 28),

              // SECTION: Product Breakdown
              _SectionTitle('Product breakdown'),
              const SizedBox(height: 12),
              _ProductBreakdownCard(
                branded: d.brandedProducts,
                generic: d.genericProducts,
                verified: d.verifiedProducts,
                unverified: d.unverifiedProducts,
                srcNutribytes: d.sourceNutribytes,
                srcOther: d.sourceOther,
                total: d.totalProducts,
              ),

              const SizedBox(height: 28),

              // SECTION: Top Scanned
              _SectionTitle('Most scanned products'),
              const SizedBox(height: 12),
              _RankedList(items: d.topScanned, accentColor: _blue, icon: Icons.bar_chart_rounded),

              const SizedBox(height: 28),

              // SECTION: Reports
              _SectionTitle('Reports dashboard'),
              const SizedBox(height: 12),
              _ReportsCard(
                total: d.totalReports,
                pending: d.reportsPending,
                resolved: d.reportsResolved,
                dismissed: d.reportsDismissed,
              ),
              const SizedBox(height: 12),
              if (d.mostReported.isNotEmpty) ...[
                _SectionTitle('Most reported products'),
                const SizedBox(height: 12),
                _RankedList(items: d.mostReported, accentColor: _red, icon: Icons.flag_rounded),
              ],

              const SizedBox(height: 28),

              // SECTION: Top Categories
              if (d.topCategories.isNotEmpty) ...[
                _SectionTitle('Top categories'),
                const SizedBox(height: 12),
                _CategoriesCard(categories: d.topCategories),
              ],

            ]),
          ),
        ),
      ],
    );
  }

  String _fmt(int n) {
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}K';
    return n.toString();
  }
}

// WIDGETS

class _AppBar extends StatelessWidget {
  final VoidCallback onRefresh;
  const _AppBar({required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 4),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(CupertinoIcons.back, color: _ink),
            onPressed: () => Navigator.pop(context),
          ),
          const Expanded(
            child: Text(
              'Analytics',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: _ink, letterSpacing: -0.5),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: _ink),
            onPressed: onRefresh,
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: _ink, letterSpacing: -0.3),
    );
  }
}

// Large stat card
class _BigStatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  const _BigStatCard({required this.label, required this.value, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 20, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 14),
          Text(value, style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900, color: color, letterSpacing: -1)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontSize: 12, color: _muted, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

// Avg score card
class _AvgScoreCard extends StatelessWidget {
  final double score;
  const _AvgScoreCard({required this.score});

  Color get _color {
    if (score >= 7) return _green;
    if (score >= 4) return _orange;
    return _red;
  }

  String get _label {
    if (score >= 7) return 'Mostly healthy catalog';
    if (score >= 4) return 'Mixed catalog';
    return 'Unhealthy catalog — action needed';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 20, offset: const Offset(0, 4))],
      ),
      child: Row(
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 72,
                height: 72,
                child: CircularProgressIndicator(
                  value: score / 10,
                  strokeWidth: 7,
                  backgroundColor: _color.withOpacity(0.1),
                  color: _color,
                  strokeCap: StrokeCap.round,
                ),
              ),
              Text(score.toStringAsFixed(1), style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: _color)),
            ],
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Platform avg score', style: TextStyle(fontSize: 13, color: _muted, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(_label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: _ink)),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: score / 10,
                    minHeight: 6,
                    backgroundColor: _color.withOpacity(0.1),
                    color: _color,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Scan trend chart
class _ScanTrendChart extends StatelessWidget {
  final List<_DayCount> data;
  const _ScanTrendChart({required this.data});

  @override
  Widget build(BuildContext context) {
    final maxVal = data.map((e) => e.count).fold(1, max).toDouble();

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 20, offset: const Offset(0, 4))],
      ),
      child: Column(
        children: [
          SizedBox(
            height: 130,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: data.map((d) {
                final fraction = maxVal > 0 ? d.count / maxVal : 0.0;
                final isToday = data.last == d;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (d.count > 0)
                          Text(
                            d.count.toString(),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: isToday ? _green : _muted,
                            ),
                          ),
                        const SizedBox(height: 4),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 600),
                          curve: Curves.easeOutCubic,
                          height: max(4.0, 100 * fraction),
                          decoration: BoxDecoration(
                            color: isToday ? _green : _green.withOpacity(0.25),
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: data.map((d) => Expanded(
              child: Text(
                d.label,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 10, color: _muted, fontWeight: FontWeight.w500),
              ),
            )).toList(),
          ),
        ],
      ),
    );
  }
}

// Score distribution card
class _ScoreDistributionCard extends StatelessWidget {
  final int buy, ok, avoid;
  const _ScoreDistributionCard({required this.buy, required this.ok, required this.avoid});

  @override
  Widget build(BuildContext context) {
    final total = buy + ok + avoid;
    final buyPct  = total > 0 ? buy  / total : 0.0;
    final okPct   = total > 0 ? ok   / total : 0.0;
    final avoidPct = total > 0 ? avoid / total : 0.0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 20, offset: const Offset(0, 4))],
      ),
      child: Column(
        children: [
          // Stacked bar
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 14,
              child: Row(
                children: [
                  if (buyPct > 0) Flexible(flex: (buyPct * 100).round(), child: Container(color: _green)),
                  if (okPct > 0) Flexible(flex: (okPct * 100).round(), child: Container(color: _orange)),
                  if (avoidPct > 0) Flexible(flex: (avoidPct * 100).round(), child: Container(color: _red)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(child: _ScoreSegment('Buy', buy, buyPct, _green, '≥ 7.0')),
              Expanded(child: _ScoreSegment('OK', ok, okPct, _orange, '4.0 – 6.9')),
              Expanded(child: _ScoreSegment('Avoid', avoid, avoidPct, _red, '< 4.0')),
            ],
          ),
        ],
      ),
    );
  }
}

class _ScoreSegment extends StatelessWidget {
  final String label;
  final int count;
  final double pct;
  final Color color;
  final String range;
  const _ScoreSegment(this.label, this.count, this.pct, this.color, this.range);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: color)),
        ),
        const SizedBox(height: 8),
        Text(count.toString(), style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: color)),
        Text('${(pct * 100).toStringAsFixed(0)}%', style: const TextStyle(fontSize: 12, color: _muted)),
        Text(range, style: const TextStyle(fontSize: 10, color: _muted)),
      ],
    );
  }
}

// Product breakdown card
class _ProductBreakdownCard extends StatelessWidget {
  final int branded, generic, verified, unverified, srcNutribytes, srcOther, total;
  const _ProductBreakdownCard({
    required this.branded, required this.generic,
    required this.verified, required this.unverified,
    required this.srcNutribytes, required this.srcOther,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 20, offset: const Offset(0, 4))],
      ),
      child: Column(
        children: [
          _BreakdownRow('Branded', branded, total, _blue, Icons.storefront_rounded),
          const SizedBox(height: 14),
          _BreakdownRow('Generic / whole food', generic, total, _green, Icons.eco_rounded),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Divider(height: 1, color: Color(0xFFE5E5EA)),
          ),
          _BreakdownRow('Verified', verified, total, _green, Icons.verified_rounded),
          const SizedBox(height: 14),
          _BreakdownRow('Unverified', unverified, total, _orange, Icons.pending_rounded),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Divider(height: 1, color: Color(0xFFE5E5EA)),
          ),
          _BreakdownRow('Added by NutriBytes', srcNutribytes, total, _purple, Icons.add_box_rounded),
          const SizedBox(height: 14),
          _BreakdownRow('Added by users / other', srcOther, total, _muted, Icons.person_add_rounded),
        ],
      ),
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  final String label;
  final int count;
  final int total;
  final Color color;
  final IconData icon;
  const _BreakdownRow(this.label, this.count, this.total, this.color, this.icon);

  @override
  Widget build(BuildContext context) {
    final pct = total > 0 ? count / total : 0.0;
    return Row(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _ink)),
                  Text(
                    '$count  (${(pct * 100).toStringAsFixed(0)}%)',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: pct,
                  minHeight: 5,
                  backgroundColor: color.withOpacity(0.1),
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// Ranked list
class _RankedList extends StatelessWidget {
  final List<_RankedProduct> items;
  final Color accentColor;
  final IconData icon;
  const _RankedList({required this.items, required this.accentColor, required this.icon});

  Color _scoreColor(double? s) {
    if (s == null) return _muted;
    if (s >= 7) return _green;
    if (s >= 4) return _orange;
    return _red;
  }

  String _verdict(double? s) {
    if (s == null) return '–';
    if (s >= 7) return 'BUY';
    if (s >= 4) return 'OK';
    return 'AVOID';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 20, offset: const Offset(0, 4))],
      ),
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        shrinkWrap: true,
        itemCount: items.length,
        separatorBuilder: (_, __) => const Divider(height: 1, indent: 56, color: Color(0xFFE5E5EA)),
        itemBuilder: (_, i) {
          final item = items[i];
          final scoreColor = _scoreColor(item.score);
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 32, height: 32,
                  decoration: BoxDecoration(
                    color: accentColor.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Center(
                    child: Text('${i + 1}', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: accentColor)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: _ink), maxLines: 1, overflow: TextOverflow.ellipsis),
                      if (item.brand != null)
                        Text(item.brand!, style: const TextStyle(fontSize: 12, color: _muted)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: scoreColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(_verdict(item.score), style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: scoreColor)),
                    ),
                    const SizedBox(height: 2),
                    Text('×${item.count}', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: accentColor)),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// Reports card
class _ReportsCard extends StatelessWidget {
  final int total, pending, resolved, dismissed;
  const _ReportsCard({required this.total, required this.pending, required this.resolved, required this.dismissed});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 20, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.flag_rounded, color: _red, size: 18),
              const SizedBox(width: 8),
              Text('$total total reports', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: _ink)),
              if (pending > 0) ...[
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: _orange.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                  child: Text('$pending pending', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: _orange)),
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _ReportStatusCell('Pending', pending, _orange, Icons.hourglass_empty_rounded)),
              const SizedBox(width: 10),
              Expanded(child: _ReportStatusCell('Resolved', resolved, _green, Icons.check_circle_rounded)),
              const SizedBox(width: 10),
              Expanded(child: _ReportStatusCell('Dismissed', dismissed, _muted, Icons.cancel_rounded)),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReportStatusCell extends StatelessWidget {
  final String label;
  final int count;
  final Color color;
  final IconData icon;
  const _ReportStatusCell(this.label, this.count, this.color, this.icon);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.07),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(height: 8),
          Text(count.toString(), style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: color)),
          Text(label, style: TextStyle(fontSize: 11, color: color.withOpacity(0.8), fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

// Categories card
class _CategoriesCard extends StatelessWidget {
  final List<_CategoryStat> categories;
  const _CategoriesCard({required this.categories});

  @override
  Widget build(BuildContext context) {
    final maxCount = categories.map((c) => c.count).fold(1, max);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 20, offset: const Offset(0, 4))],
      ),
      child: Column(
        children: categories.map((cat) {
          final frac = cat.count / maxCount;
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Row(
              children: [
                Text(cat.icon, style: const TextStyle(fontSize: 20)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(cat.name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _ink)),
                          Text('${cat.count}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: _blue)),
                        ],
                      ),
                      const SizedBox(height: 5),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: frac,
                          minHeight: 6,
                          backgroundColor: _blue.withOpacity(0.08),
                          color: _blue,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

// Error view
class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline_rounded, size: 48, color: _red),
            const SizedBox(height: 16),
            const Text('Failed to load analytics', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: _ink)),
            const SizedBox(height: 8),
            Text(message, style: const TextStyle(fontSize: 13, color: _muted), textAlign: TextAlign.center),
            const SizedBox(height: 24),
            CupertinoButton.filled(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}