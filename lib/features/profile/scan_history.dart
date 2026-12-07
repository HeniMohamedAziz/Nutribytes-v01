import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:nutribytev01/supabase/supabase_init.dart';
import 'package:nutribytev01/features/product/product.dart';
import 'package:nutribytev01/features/profile/profile.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> with SingleTickerProviderStateMixin {
  final _supabase = SupabaseManager().client;

  // Data State
  List<Map<String, dynamic>> _allHistory = [];
  List<Map<String, dynamic>> _filteredHistory = [];

  // User Profile State
  String _userAvatarUrl = '';
  String _userName = 'User';
  bool _isAdmin = false;
  bool _isLoading = true;

  // Search State
  final TextEditingController _searchController = TextEditingController();

  // Animation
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
      curve: Curves.easeOut,
    );

    _loadUserData();

    // Listen for search changes
    _searchController.addListener(_onSearchChanged);

    // Listen for profile changes to silently update the header
    ProfileScreen.profileNotifier.addListener(_onProfileUpdated);
  }

  void _onProfileUpdated() {
    if (mounted) _loadUserData(silent: true);
  }

  @override
  void dispose() {
    ProfileScreen.profileNotifier.removeListener(_onProfileUpdated);
    _searchController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final query = _searchController.text.toLowerCase().trim();
    setState(() {
      if (query.isEmpty) {
        _filteredHistory = List.from(_allHistory);
      } else {
        _filteredHistory = _allHistory.where((item) {
          final product = item['products'];
          if (product == null) return false;
          final name = (product['name'] ?? '').toLowerCase();
          final brand = (product['brand'] ?? '').toLowerCase();
          return name.contains(query) || brand.contains(query);
        }).toList();
      }
    });
  }

  Future<void> _loadUserData({bool silent = false}) async {
    if (!silent) setState(() => _isLoading = true);
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return;

    try {
      final profile = await _supabase.from('profiles').select().eq('id', userId).single();
      _userAvatarUrl = profile['avatar_url'] ?? '';
      _userName = profile['username'] ?? 'User';
      _isAdmin = profile['role'] == 'admin';

      // Fetch from scan_history and join with products
      final data = await _supabase
          .from('scan_history')
          .select('''
            id,
            scanned_at,
            product_id,
            products (
              id, name, brand, image_url, nutribytes_score,
              nutrition_facts (calories, protein_g, total_fat_g, total_sugars_g, sodium_mg, dietary_fiber_g, saturated_fat_g)
            )
          ''')
          .eq('user_id', userId)
          .order('scanned_at', ascending: false);

      if (mounted) {
        setState(() {
          _allHistory = List<Map<String, dynamic>>.from(data);
          _filteredHistory = List.from(_allHistory);
          _isLoading = false;
        });
        _fadeController.forward();
        if (_searchController.text.isNotEmpty) _onSearchChanged();
      }
    } catch (e) {
      debugPrint("Error loading history: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _removeHistory(String historyId) async {
    final existingIndex = _allHistory.indexWhere((element) => element['id'] == historyId);
    final existingItem = existingIndex != -1 ? _allHistory[existingIndex] : null;

    setState(() {
      _allHistory.removeWhere((element) => element['id'] == historyId);
      _onSearchChanged();
    });

    try {
      await _supabase.from('scan_history').delete().eq('id', historyId);
    } catch (e) {
      if (existingItem != null && mounted) {
        setState(() {
          _allHistory.insert(existingIndex, existingItem);
          _onSearchChanged();
        });
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Could not remove item from history")));
      }
    }
  }

  // --- STRICT DB SCORING ---
  double? _getScore(Map<String, dynamic> item) {
    dynamic dbScore = item['products']?['nutribytes_score'];
    if (dbScore != null) {
      return (dbScore is int) ? dbScore.toDouble() : (dbScore as double);
    }
    return null;
  }

  String _getGreeting() {
    final h = DateTime.now().hour;
    return h < 12 ? 'Good Morning' : (h < 17 ? 'Good Afternoon' : 'Good Evening');
  }

  // Simple date formatter to avoid needing the intl package
  String _formatDate(String isoString) {
    try {
      final date = DateTime.parse(isoString).toLocal();
      return "${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}";
    } catch (e) {
      return "Unknown date";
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
          physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          slivers: [
            CupertinoSliverRefreshControl(
              onRefresh: () => _loadUserData(silent: true),
              builder: (context, refreshState, pulledExtent, refreshTriggerPullDistance, refreshIndicatorExtent) {
                final double opacity = (pulledExtent / 50.0).clamp(0.0, 1.0);
                return Container(
                  height: pulledExtent,
                  alignment: Alignment.bottomCenter,
                  padding: const EdgeInsets.only(bottom: 20),
                  child: Opacity(
                    opacity: opacity,
                    child: CupertinoActivityIndicator(
                      radius: 14,
                      animating: refreshState == RefreshIndicatorMode.refresh || refreshState == RefreshIndicatorMode.armed,
                    ),
                  ),
                );
              },
            ),

            SliverSafeArea(
              sliver: SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    const SizedBox(height: 20),
                    _buildHeader(),
                    const SizedBox(height: 32),
                    _buildSearchBar(),
                    const SizedBox(height: 28),
                    _buildSectionHeader("Scan History", Icons.history_rounded),
                    const SizedBox(height: 20),

                    if (_filteredHistory.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 40),
                        child: Center(
                          child: Column(
                            children: [
                              Icon(
                                  _searchController.text.isNotEmpty ? Icons.search_off : CupertinoIcons.clock,
                                  size: 48,
                                  color: Colors.grey.shade300
                              ),
                              const SizedBox(height: 16),
                              Text(
                                _searchController.text.isNotEmpty
                                    ? "No history found matching '${_searchController.text}'"
                                    : "No scan history yet",
                                style: TextStyle(color: Colors.grey.shade500, fontSize: 16),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _filteredHistory.length,
                        itemBuilder: (context, index) {
                          final historyItem = _filteredHistory[index];
                          return _buildPremiumCard(historyItem);
                        },
                      ),
                  ]),
                ),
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
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_getGreeting(), style: TextStyle(fontSize: 15, color: Colors.black.withOpacity(0.5))),
            const SizedBox(height: 2),
            Text(
                _isAdmin ? "Admin" : _userName,
                style: const TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -1,
                    color: Color(0xFF1C1C1E)
                )
            ),
          ],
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

  Widget _buildSearchBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 16, offset: const Offset(0, 4))],
      ),
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: "Filter history...",
          hintStyle: TextStyle(color: Colors.grey.shade400),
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

  Widget _buildSectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xFF007AFF).withOpacity(0.1), // Blue for history
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, size: 22, color: const Color(0xFF007AFF)),
        ),
        const SizedBox(width: 14),
        Text(
          title,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
            color: Color(0xFF1C1C1E),
          ),
        ),
      ],
    );
  }

  Widget _buildPremiumCard(Map<String, dynamic> historyItem) {
    final p = historyItem['products'];
    if (p == null) return const SizedBox();

    final score = _getScore(historyItem);
    String scoreText = score != null ? score.toStringAsFixed(1) : "N/A";

    Color scoreColor;
    if (score == null) {
      scoreColor = Colors.grey;
    } else {
      scoreColor = score >= 7.0 ? const Color(0xFF34C759) : (score >= 4.0 ? const Color(0xFFFF9500) : const Color(0xFFFF3B30));
    }

    final String scanDate = historyItem['scanned_at'] != null
        ? _formatDate(historyItem['scanned_at'])
        : '';

    return GestureDetector(
      onTap: () => ProductDetailModal.show(context, p['id']),
      child: Container(
        margin: const EdgeInsets.only(bottom: 20),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF1D1D35).withOpacity(0.04),
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
            BoxShadow(
              color: const Color(0xFF1D1D35).withOpacity(0.08),
              blurRadius: 30,
              offset: const Offset(0, 15),
              spreadRadius: -5,
            ),
          ],
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: p['image_url'] != null
                  ? Image.network(p['image_url'], width: 80, height: 80, fit: BoxFit.cover)
                  : Container(
                width: 80, height: 80,
                color: const Color(0xFFF2F2F7),
                child: const Icon(Icons.fastfood, color: Colors.grey),
              ),
            ),
            const SizedBox(width: 16),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p['name'] ?? "Unknown",
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, height: 1.2),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        p['brand'] ?? "Generic",
                        style: TextStyle(color: Colors.grey.shade500, fontSize: 13, fontWeight: FontWeight.w500),
                      ),
                      if (scanDate.isNotEmpty) ...[
                        Text(
                          " • ",
                          style: TextStyle(color: Colors.grey.shade400, fontSize: 13),
                        ),
                        Text(
                          scanDate,
                          style: TextStyle(color: Colors.grey.shade400, fontSize: 12, fontWeight: FontWeight.w500),
                        ),
                      ]
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: scoreColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: scoreColor.withOpacity(0.3)),
                        ),
                        child: Text(
                          scoreText,
                          style: TextStyle(color: scoreColor, fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        "${(p['nutrition_facts'] as List?)?.first?['calories'] ?? '-'} kcal",
                        style: TextStyle(color: Colors.grey.shade500, fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            GestureDetector(
              onTap: () => _removeHistory(historyItem['id']),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: const BoxDecoration(
                  color: Color(0xFFF2F2F7),
                  shape: BoxShape.circle,
                ),
                child: const Icon(CupertinoIcons.trash, color: Colors.grey, size: 20),
              ),
            ),
            const SizedBox(width: 4),
          ],
        ),
      ),
    );
  }
}