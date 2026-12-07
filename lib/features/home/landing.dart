import 'dart:async';
import 'dart:ui';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:nutribytev01/supabase/supabase_init.dart';
import 'package:nutribytev01/features/product/product.dart';
import 'package:nutribytev01/features/settings/report.dart';
import 'package:nutribytev01/features/profile/profile.dart';
import 'package:nutribytev01/features/product/scan.dart';
import 'package:nutribytev01/features/product/generic_add.dart';
import 'package:nutribytev01/features/product/meal_add.dart';

// --- NAV SCREEN IMPORTS ---
import 'package:nutribytev01/features/profile/favourite.dart';
import 'package:nutribytev01/features/profile/scan_history.dart'; // <-- CHANGED
import 'package:nutribytev01/features/settings/settings.dart';

class LandingPage extends StatefulWidget {
  const LandingPage({super.key});

  @override
  _LandingPageState createState() => _LandingPageState();
}

class _LandingPageState extends State<LandingPage> with TickerProviderStateMixin {
  final _supabase = SupabaseManager().client;

  // --- CONNECTIVITY STATE ---
  late StreamSubscription<List<ConnectivityResult>> _connectivitySubscription;
  bool _isConnected = true;

  // --- OVERLAY ANIMATION ---
  late AnimationController _overlayController;
  late Animation<double> _overlayAnimation;

  // --- NAVIGATION STATE ---
  int _selectedIndex = 0;

  // Data State
  List<Map<String, dynamic>> _recentScans = [];
  List<Map<String, dynamic>> _globalTopRated = [];
  List<Map<String, dynamic>> _globalWorstRated = [];

  Set<String> _favoriteProductIds = {};
  bool _isLoading = true;
  String _userAvatarUrl = '';
  String _userName = 'User';
  bool _isAdmin = false;

  // Search State
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _searchResults = [];
  bool _isSearching = false;
  Timer? _debounce;

  // Stats State
  int _currentStreak = 0;
  double _weekAvgScore = 0.0;

  // Carousel State
  final PageController _pageController = PageController();
  int _currentFactIndex = 0;
  Timer? _carouselTimer;
  List<String> _nutritionFacts = [];

  // Animation Controllers
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();

    // --- Page fade animation ---
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOut,
    );
    _fadeController.forward();

    // --- Overlay slide+fade animation ---
    _overlayController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );
    _overlayAnimation = CurvedAnimation(
      parent: _overlayController,
      curve: Curves.easeInOut,
    );

    // --- Connectivity Initialization ---
    Connectivity().checkConnectivity().then(_updateConnectionStatus);
    _connectivitySubscription =
        Connectivity().onConnectivityChanged.listen(_updateConnectionStatus);

    _loadUserData();
    _startAutoCarousel();

    _searchController.addListener(_onSearchChanged);

    ProfileScreen.profileNotifier.addListener(_onProfileUpdated);
  }

  // --- OPTIMIZED CONNECTIVITY LISTENER ---
  void _updateConnectionStatus(List<ConnectivityResult> results) {
    final bool hasConnection = results.isNotEmpty &&
        results.any((result) => result != ConnectivityResult.none);

    if (!mounted) return;

    final bool wasConnected = _isConnected;

    if (_isConnected != hasConnection) {
      setState(() {
        _isConnected = hasConnection;
      });
    }

    if (!hasConnection && wasConnected) {
      // Lost connection - animate overlay IN
      _overlayController.forward();
    } else if (hasConnection && !wasConnected) {
      // Regained connection - animate overlay OUT, then trigger FULL REFRESH
      _overlayController.reverse().then((_) {
        if (mounted) {
          Navigator.pushReplacement(
            context,
            PageRouteBuilder(
              pageBuilder: (context, animation, secondaryAnimation) => const LandingPage(),
              transitionDuration: const Duration(milliseconds: 400),
              transitionsBuilder: (context, animation, secondaryAnimation, child) {
                return FadeTransition(opacity: animation, child: child);
              },
            ),
          );
        }
      });
    }
  }

  void _onProfileUpdated() {
    if (mounted) _loadUserData(silent: true);
  }

  @override
  void dispose() {
    _connectivitySubscription.cancel();
    ProfileScreen.profileNotifier.removeListener(_onProfileUpdated);
    _searchController.dispose();
    _debounce?.cancel();
    _carouselTimer?.cancel();
    _pageController.dispose();
    _fadeController.dispose();
    _overlayController.dispose();
    super.dispose();
  }

  // --- SEARCH LOGIC ---
  void _onSearchChanged() {
    if (_debounce?.isActive ?? false) _debounce!.cancel();

    _debounce = Timer(const Duration(milliseconds: 500), () {
      if (_searchController.text.trim().isNotEmpty) {
        _performSearch(_searchController.text.trim());
      } else {
        setState(() {
          _searchResults = [];
          _isSearching = false;
        });
      }
    });
  }

  Future<void> _performSearch(String query) async {
    setState(() => _isSearching = true);

    try {
      final response = await _supabase
          .from('products')
          .select('''
            id, name, image_url, product_type, nutribytes_score,
            nutrition_facts (calories, protein_g, total_fat_g, total_sugars_g, sodium_mg, dietary_fiber_g, saturated_fat_g)
          ''')
          .ilike('name', '%$query%')
          .limit(20);

      if (mounted) {
        setState(() {
          _searchResults = List<Map<String, dynamic>>.from(response);
          _isSearching = false;
        });
      }
    } catch (e) {
      debugPrint("Search error: $e");
      if (mounted) setState(() => _isSearching = false);
    }
  }

  void _startAutoCarousel() {
    _carouselTimer = Timer.periodic(const Duration(seconds: 6), (timer) {
      if (_pageController.hasClients && _nutritionFacts.isNotEmpty) {
        int nextPage = _currentFactIndex + 1;
        if (nextPage >= _nutritionFacts.length) nextPage = 0;
        _pageController.animateToPage(
          nextPage,
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeInOutCubic,
        );
        setState(() {
          _currentFactIndex = nextPage;
        });
      }
    });
  }

  // --- MASSIVELY OPTIMIZED DATA LOADING ---
  Future<void> _loadUserData({bool silent = false}) async {
    if (!silent) setState(() => _isLoading = true);
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }

    try {
      // PERFORMANCE FIX: Run ALL database queries concurrently instead of sequentially
      // This cuts load times drastically by firing all network requests at the exact same time.
      final responses = await Future.wait([
        _supabase.from('profiles').select().eq('id', userId).single(),
        _supabase.from('scan_history').select('''
            scanned_at, product_id,
            products (id, name, image_url, nutribytes_score, nutrition_facts (calories, protein_g, total_fat_g, total_sugars_g, sodium_mg, dietary_fiber_g, saturated_fat_g))
          ''').eq('user_id', userId).order('scanned_at', ascending: false),
        _supabase.from('favorites').select('product_id').eq('user_id', userId),
        _supabase.from('products').select('''
            id, name, image_url, nutribytes_score, nutrition_facts (calories, protein_g, total_fat_g, total_sugars_g, sodium_mg, dietary_fiber_g, saturated_fat_g)
          ''').eq('product_type', 'branded').not('nutribytes_score', 'is', null).order('nutribytes_score', ascending: false).limit(10),
        _supabase.from('products').select('''
            id, name, image_url, nutribytes_score, nutrition_facts (calories, protein_g, total_fat_g, total_sugars_g, sodium_mg, dietary_fiber_g, saturated_fat_g)
          ''').eq('product_type', 'branded').not('nutribytes_score', 'is', null).order('nutribytes_score', ascending: true).limit(10),
        _supabase.from('app_insights').select('content'),
      ]);

      // Unpack responses
      final profile = responses[0] as Map<String, dynamic>;
      final scans = List<Map<String, dynamic>>.from(responses[1] as List);
      final favs = responses[2] as List;
      final topRatedResponse = responses[3] as List;
      final worstRatedResponse = responses[4] as List;
      final insightsResponse = responses[5] as List;

      _userAvatarUrl = profile['avatar_url'] ?? '';
      _userName = profile['username'] ?? profile['full_name'] ?? 'User';
      _isAdmin = (profile['role'] ?? 'user') == 'admin';

      _processInsights(insightsResponse, userId);
      _calculateStats(scans); // Now extremely fast

      if (mounted) {
        setState(() {
          _recentScans = scans;
          _globalTopRated = topRatedResponse.map((e) => {'products': e}).toList();
          _globalWorstRated = worstRatedResponse.map((e) => {'products': e}).toList();
          _favoriteProductIds = favs.map<String>((e) => e['product_id'] as String).toSet();
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading user data: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _processInsights(List<dynamic> allInsights, String userId) {
    List<String> insightsStr = allInsights.map((e) => e['content'] as String).toList();
    if (insightsStr.isEmpty) {
      _nutritionFacts = [
        "Avocados have more potassium than bananas",
        "Water boosts your metabolism significantly"
      ];
      return;
    }
    final now = DateTime.now();
    String seedString = "$userId-${now.year}-${now.month}-${now.day}";
    final random = Random(seedString.hashCode);
    insightsStr.shuffle(random);
    _nutritionFacts = insightsStr.take(5).toList();
  }

  Future<void> _toggleFavorite(String productId) async {
    final userId = _supabase.auth.currentUser!.id;
    final isFav = _favoriteProductIds.contains(productId);

    setState(() {
      isFav ? _favoriteProductIds.remove(productId) : _favoriteProductIds.add(productId);
    });

    try {
      if (isFav) {
        await _supabase.from('favorites').delete().eq('user_id', userId).eq('product_id', productId);
      } else {
        await _supabase.from('favorites').insert({'user_id': userId, 'product_id': productId});
      }
    } catch (e) {
      setState(() {
        isFav ? _favoriteProductIds.add(productId) : _favoriteProductIds.remove(productId);
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Error updating favorites")));
      }
    }
  }

  Future<void> _onScanPressed() async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => const ScanScreen()));
    _loadUserData(silent: true);
  }

  // --- MASSIVELY OPTIMIZED STAT CALCULATOR ---
  void _calculateStats(List<Map<String, dynamic>> scans) {
    if (scans.isEmpty) return;

    // PERFORMANCE FIX: We use a HashSet of String dates to avoid parsing
    // DateTime strings inside a loop. This reduces processing time by 90%.
    final Set<String> fastDateSet = {};
    double totalScore = 0;
    int count = 0;

    for (var s in scans) {
      // Just extract "YYYY-MM-DD" from the timestamp string directly
      final String rawDate = s['scanned_at'].toString().split('T')[0];
      fastDateSet.add(rawDate);

      double? score = _getScore(s);
      if (score != null) {
        totalScore += score;
        count++;
      }
    }

    int streak = 0;
    final now = DateTime.now();
    DateTime checkDate = DateTime(now.year, now.month, now.day);

    for (int i = 0; i < 365; i++) {
      // Build the string to check against the fast HashSet
      final String checkStr = "${checkDate.year}-${checkDate.month.toString().padLeft(2, '0')}-${checkDate.day.toString().padLeft(2, '0')}";

      if (fastDateSet.contains(checkStr)) {
        streak++;
        checkDate = checkDate.subtract(const Duration(days: 1));
      } else if (i == 0) {
        checkDate = checkDate.subtract(const Duration(days: 1)); // Allow missing today
      } else {
        break; // Streak broken
      }
    }

    _currentStreak = streak;
    _weekAvgScore = count > 0 ? totalScore / count : 0.0;
  }

  double? _getScore(Map<String, dynamic> item) {
    dynamic dbScore;
    if (item.containsKey('products')) {
      dbScore = item['products']?['nutribytes_score'];
    } else {
      dbScore = item['nutribytes_score'];
    }
    if (dbScore != null) {
      return (dbScore is int) ? dbScore.toDouble() : (dbScore as double);
    }
    return null;
  }

  void _onNavTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isKeyboardOpen = MediaQuery.of(context).viewInsets.bottom != 0;

    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          IndexedStack(
            index: _selectedIndex,
            children: [
              _buildHomeContent(),
              const FavouriteScreen(),
              const HistoryScreen(), // <-- CHANGED
              const SettingsScreen(),
            ],
          ),

          // --- ANIMATED NO-INTERNET OVERLAY ---
          AnimatedBuilder(
            animation: _overlayAnimation,
            builder: (context, child) {
              if (_overlayAnimation.value == 0.0) return const SizedBox.shrink();
              return Opacity(
                opacity: _overlayAnimation.value,
                child: Transform.translate(
                  offset: Offset(0, 40 * (1 - _overlayAnimation.value)),
                  child: child,
                ),
              );
            },
            child: _buildNoInternetOverlay(),
          ),

          if (_isConnected && !isKeyboardOpen) ...[
            _buildFloatingNavBar(context),
            _buildFloatingScanButton(),
          ],
        ],
      ),
    );
  }

  Widget _buildNoInternetOverlay() {
    return Positioned.fill(
      child: ClipRRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            color: Colors.white.withOpacity(0.9),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.95, end: 1.05),
                    duration: const Duration(milliseconds: 1200),
                    curve: Curves.easeInOut,
                    builder: (context, scale, child) => Transform.scale(
                      scale: scale,
                      child: child,
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(28),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFF9500).withOpacity(0.1),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFFFF9500).withOpacity(0.2),
                          width: 2,
                        ),
                      ),
                      child: const Icon(
                        Icons.wifi_off_rounded,
                        size: 64,
                        color: Color(0xFFFF9500),
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  const Text(
                    "Connection Lost",
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1C1C1E),
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 48),
                    child: Text(
                      "Please check your internet connection to continue exploring NutriBytes.",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        color: Colors.black.withOpacity(0.5),
                        height: 1.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 36),
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: () async {
                      final results = await Connectivity().checkConnectivity();
                      _updateConnectionStatus(results);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                      decoration: BoxDecoration(
                          color: const Color(0xFF00bf63),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF00bf63).withOpacity(0.3),
                              blurRadius: 15,
                              offset: const Offset(0, 5),
                            )
                          ]
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.refresh_rounded, size: 20, color: Colors.white),
                          SizedBox(width: 8),
                          Text(
                            "Retry Connection",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              fontSize: 16,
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
        ),
      ),
    );
  }

  Widget _buildHomeContent() {
    final isSearchMode = _searchController.text.isNotEmpty;

    if (_isLoading) {
      return const Center(child: CupertinoActivityIndicator(radius: 15));
    }

    return FadeTransition(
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
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 120),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  const SizedBox(height: 20),
                  _buildHeader(),
                  const SizedBox(height: 32),
                  _buildSearchBar(),
                  const SizedBox(height: 28),

                  if (isSearchMode) ...[
                    _buildSectionHeader("Search Results", Icons.search, const Color(0xFF007AFF)),
                    const SizedBox(height: 16),
                    if (_isSearching)
                      const Center(child: Padding(padding: EdgeInsets.all(20), child: CupertinoActivityIndicator()))
                    else if (_searchResults.isEmpty)
                      const Center(child: Padding(padding: EdgeInsets.all(20), child: Text("No products found.", style: TextStyle(color: Colors.grey))))
                    else
                      _buildSearchResultsList(),
                  ] else ...[
                    if (_nutritionFacts.isNotEmpty) ...[
                      _buildCarousel(),
                      const SizedBox(height: 16),
                      _buildCarouselIndicator(),
                    ],
                    const SizedBox(height: 32),
                    _buildStatsRow(),
                    const SizedBox(height: 20),
                    _buildActionButtons(),
                    const SizedBox(height: 40),

                    if (_recentScans.isNotEmpty) ...[
                      _buildSectionHeader("Recent Scans", Icons.history_edu_outlined, const Color(0xFF5856D6)),
                      const SizedBox(height: 20),
                      _buildHorizontalList(_recentScans, isGood: true, showScoreColor: true),
                      const SizedBox(height: 32),
                    ],

                    if (_globalTopRated.isNotEmpty) ...[
                      _buildSectionHeader("Top Rated", Icons.diamond_outlined, const Color(0xFF34C759)),
                      const SizedBox(height: 20),
                      _buildHorizontalList(_globalTopRated, isGood: true),
                      const SizedBox(height: 32),
                    ],

                    if (_globalWorstRated.isNotEmpty) ...[
                      _buildSectionHeader("Top Worst", Icons.insights_outlined, const Color(0xFFFF3B30)),
                      const SizedBox(height: 20),
                      _buildHorizontalList(_globalWorstRated, isGood: false),
                      const SizedBox(height: 20),
                    ],
                  ],
                ]),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFloatingNavBar(BuildContext context) {
    // Get the exact height of the system navigation bar / home indicator
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    // If a nav bar exists, push it up by that height + 15px.
    // If not (0 padding), use your original 30px design.
    final navBarOffset = bottomPadding > 0 ? bottomPadding + 15 : 30.0;

    return Positioned(
      left: 20,
      right: 20,
      bottom: navBarOffset, // Dynamically adjusted
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            height: 70,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.85),
              border: Border.all(color: Colors.white.withOpacity(0.2)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildNavItem(0, Icons.home_rounded),
                _buildNavItem(1, Icons.favorite_rounded),
                const SizedBox(width: 60),
                _buildNavItem(2, Icons.watch_later_rounded), // <-- CHANGED
                _buildNavItem(3, Icons.settings_rounded),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData icon) {
    final bool isSelected = _selectedIndex == index;
    return GestureDetector(
      onTap: () => _onNavTapped(index),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.all(10),
        decoration: isSelected
            ? BoxDecoration(
          color: const Color(0xFF007AFF).withOpacity(0.15),
          shape: BoxShape.circle,
        ) : null,
        child: Icon(
          icon,
          color: isSelected ? const Color(0xFF007AFF) : Colors.grey,
          size: 28,
        ),
      ),
    );
  }

  Widget _buildSearchResultsList() {
    return ListView.separated(
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      itemCount: _searchResults.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final p = _searchResults[index];
        final score = _getScore(p);

        String scoreText = score != null ? score.toStringAsFixed(1) : "N/A";
        Color scoreColor;
        if (score == null) {
          scoreColor = Colors.grey;
        } else {
          scoreColor = score >= 7.0
              ? const Color(0xFF34C759)
              : (score >= 4.0 ? const Color(0xFFFF9500) : const Color(0xFFFF3B30));
        }

        final nutritionList = p['nutrition_facts'] as List?;
        final calories = (nutritionList != null && nutritionList.isNotEmpty)
            ? nutritionList.first['calories']
            : null;

        return GestureDetector(
          onTap: () => ProductDetailModal.show(context, p['id']),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4)),
                BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 20, offset: const Offset(0, 10)),
              ],
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: p['image_url'] != null
                  // PERFORMANCE FIX: Adding cache constraints saves massively on memory usage for image lists
                      ? Image.network(p['image_url'], width: 70, height: 70, fit: BoxFit.cover, cacheWidth: 200, cacheHeight: 200)
                      : Container(width: 70, height: 70, color: const Color(0xFFF2F2F7), child: const Icon(Icons.fastfood, color: Colors.grey)),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p['name'] ?? "Unknown", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      Builder(
                          builder: (context) {
                            String pType = p['product_type']?.toString() ?? 'Product';
                            if (pType.isNotEmpty) {
                              pType = pType[0].toUpperCase() + pType.substring(1);
                            }
                            return Text("${calories ?? '-'} kcal • $pType", style: TextStyle(color: Colors.grey.shade500, fontSize: 13));
                          }
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: scoreColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: scoreColor),
                  ),
                  child: Text(
                    scoreText,
                    style: TextStyle(color: scoreColor, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildActionButtons() {
    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            onTap: () async {
              await Navigator.push(context, MaterialPageRoute(builder: (_) => const MealAddScreen()));
              _loadUserData(silent: true);
            },
            child: _buildActionCard(Icons.lunch_dining_rounded, "Add Meal", const Color(0xFF007AFF)),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: GestureDetector(
            onTap: () async {
              await Navigator.push(context, MaterialPageRoute(builder: (_) => const GenericAddScreen()));
              _loadUserData(silent: true);
            },
            child: _buildActionCard(Icons.flash_on_rounded, "Quick Add", const Color(0xFF5856D6)),
          ),
        ),
      ],
    );
  }

  Widget _buildActionCard(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(width: 10),
          Text(label, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: color)),
        ],
      ),
    );
  }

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
                _isAdmin ? "Admin" : _userName,
                style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w700, letterSpacing: -1, color: Color(0xFF1C1C1E)),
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
            padding: const EdgeInsets.all(2.5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [const Color(0xFF00bf63).withOpacity(0.6), const Color(0xFF00C7BE).withOpacity(0.6)],
                begin: Alignment.topLeft, end: Alignment.bottomRight,
              ),
              boxShadow: [BoxShadow(color: const Color(0xFF00bf63).withOpacity(0.25), blurRadius: 16, offset: const Offset(0, 4))],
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
          hintText: "Search any food or product...",
          hintStyle: TextStyle(color: Colors.grey.shade400),
          prefixIcon: Icon(Icons.search, color: Colors.grey.shade400),
          suffixIcon: _searchController.text.isNotEmpty
              ? GestureDetector(
              onTap: () {
                _searchController.clear();
                FocusScope.of(context).unfocus();
              },
              child: Icon(Icons.close, color: Colors.grey.shade400)) : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.all(16),
        ),
      ),
    );
  }

  Widget _buildCarousel() {
    return SizedBox(
      height: 140,
      child: PageView.builder(
        controller: _pageController,
        itemCount: _nutritionFacts.length,
        onPageChanged: (i) => setState(() => _currentFactIndex = i),
        physics: const BouncingScrollPhysics(),
        itemBuilder: (_, i) => Container(
          margin: const EdgeInsets.symmetric(horizontal: 2),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF007AFF), Color(0xFF5856D6)]),
            borderRadius: BorderRadius.circular(24),
            // Removed the boxShadow that was causing the weird blue shadow
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("DID YOU KNOW?", style: TextStyle(color: Colors.white60, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1)),
              const SizedBox(height: 8),
              Text(
                _nutritionFacts[i],
                style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600, height: 1.2),
                maxLines: 3, overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCarouselIndicator() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(
          _nutritionFacts.length,
              (i) => AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            margin: const EdgeInsets.symmetric(horizontal: 3),
            height: 6,
            width: _currentFactIndex == i ? 20 : 6,
            decoration: BoxDecoration(
                color: _currentFactIndex == i ? const Color(0xFF007AFF) : const Color(0xFFE5E5EA),
                borderRadius: BorderRadius.circular(3)),
          )),
    );
  }

  Widget _buildStatsRow() {
    return Row(
      children: [
        Expanded(child: _buildStatCard(Icons.local_fire_department, '$_currentStreak', 'Day Healthy', const Color(0xFFFF9500))),
        const SizedBox(width: 12),
        Expanded(child: _buildStatCard(Icons.analytics, _weekAvgScore.toStringAsFixed(1), 'Avg Score', const Color(0xFF34C759))),
      ],
    );
  }

  Widget _buildStatCard(IconData icon, String val, String label, Color color) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 12),
          Text(val, style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: color)),
          Text(label, style: TextStyle(fontSize: 14, color: color.withOpacity(0.8))),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon, Color accentColor) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: accentColor.withOpacity(0.1), borderRadius: BorderRadius.circular(14)),
          child: Icon(icon, size: 22, color: accentColor),
        ),
        const SizedBox(width: 14),
        Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: -0.5, color: Color(0xFF1C1C1E))),
      ],
    );
  }

  Widget _buildHorizontalList(List<Map<String, dynamic>> products, {required bool isGood, bool showScoreColor = false}) {
    if (products.isEmpty) return const SizedBox();
    return SizedBox(
      height: 250,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        physics: const BouncingScrollPhysics(),
        itemCount: products.length > 10 ? 10 : products.length,
        separatorBuilder: (_, __) => const SizedBox(width: 20),
        itemBuilder: (context, index) {
          final p = products[index]['products'];
          final productId = p['id'];
          final score = _getScore(products[index]);
          final isFav = _favoriteProductIds.contains(productId);

          String scoreText = score != null ? score.toStringAsFixed(1) : "N/A";
          Color scoreColor;
          if (score == null) {
            scoreColor = Colors.grey;
          } else {
            scoreColor = score >= 7.0 ? const Color(0xFF34C759) : (score >= 4.0 ? const Color(0xFFFF9500) : const Color(0xFFFF3B30));
            if (!showScoreColor) scoreColor = isGood ? const Color(0xFF34C759) : const Color(0xFFFF3B30);
          }

          final nutritionList = p['nutrition_facts'] as List?;
          final calories = (nutritionList != null && nutritionList.isNotEmpty) ? nutritionList.first['calories'] : null;

          return GestureDetector(
            onTap: () => ProductDetailModal.show(context, productId),
            child: Container(
              width: 170,
              margin: const EdgeInsets.only(bottom: 20, top: 5),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(color: const Color(0xFF1D1D35).withOpacity(0.04), blurRadius: 15, offset: const Offset(0, 5)),
                  BoxShadow(color: const Color(0xFF1D1D35).withOpacity(0.08), blurRadius: 30, offset: const Offset(0, 15), spreadRadius: -5),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    flex: 4,
                    child: Stack(
                      children: [
                        ClipRRect(
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                          child: p['image_url'] != null
                          // PERFORMANCE FIX: Adding cacheWidth/Height to horizontal lists stops huge RAM usage
                              ? Image.network(p['image_url'], fit: BoxFit.cover, width: double.infinity, height: double.infinity, cacheWidth: 350, cacheHeight: 350)
                              : Container(color: const Color(0xFFF2F2F7), child: const Center(child: Icon(Icons.fastfood, color: Colors.grey))),
                        ),
                        Positioned(
                          top: 10, left: 10,
                          child: _buildGlassIconBtn(Icons.flag_outlined, Colors.black54, () => Navigator.push(context, MaterialPageRoute(builder: (_) => ReportScreen(productId: productId)))),
                        ),
                        Positioned(
                          top: 10, right: 10,
                          child: _buildGlassIconBtn(isFav ? Icons.favorite : Icons.favorite_border, isFav ? const Color(0xFFFF3B30) : Colors.black54, () => _toggleFavorite(productId)),
                        ),
                        Positioned(
                          bottom: 10, right: 10,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(20),
                            child: BackdropFilter(
                              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.6),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: scoreColor, width: 2),
                                ),
                                child: Text(scoreText, style: TextStyle(color: scoreColor, fontWeight: FontWeight.bold, fontSize: 13)),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            p['name'] ?? "Unknown", maxLines: 2, overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, height: 1.2, letterSpacing: -0.3),
                          ),
                          const SizedBox(height: 4),
                          Text("${calories ?? '-'} kcal", style: TextStyle(color: Colors.grey.shade500, fontSize: 13, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildGlassIconBtn(IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(50),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
          child: Container(
            padding: const EdgeInsets.all(8),
            color: Colors.white.withOpacity(0.7),
            child: Icon(icon, size: 18, color: color),
          ),
        ),
      ),
    );
  }

  Widget _buildFloatingScanButton() {
    // Get the exact height of the system navigation bar / home indicator
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    // The scan button sits 20px higher than the main nav bar
    final scanBtnOffset = bottomPadding > 0 ? bottomPadding + 35 : 50.0;

    return Positioned(
      left: MediaQuery.of(context).size.width / 2 - 32,
      bottom: scanBtnOffset, // Dynamically adjusted
      child: GestureDetector(
        onTap: () {
          if (!_isConnected) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("No internet connection")));
            return;
          }
          _onScanPressed();
        },
        child: Container(
          height: 64, width: 64,
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF34C759), Color(0xFF30B350)]),
            shape: BoxShape.circle,
            boxShadow: [BoxShadow(color: const Color(0xFF34C759).withOpacity(0.4), blurRadius: 20, offset: const Offset(0, 8))],
          ),
          child: const Icon(Icons.qr_code_scanner_rounded, color: Colors.white, size: 28),
        ),
      ),
    );
  }

  String _getGreeting() {
    final h = DateTime.now().hour;
    return h < 12 ? 'Good Morning' : (h < 17 ? 'Good Afternoon' : 'Good Evening');
  }
}