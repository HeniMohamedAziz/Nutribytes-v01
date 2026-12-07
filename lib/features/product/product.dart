import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:nutribytev01/supabase/supabase_init.dart';
import 'package:nutribytev01/features/product/edit_product.dart';
import 'package:nutribytev01/features/settings/report.dart';

class ProductDetailModal {
  static void show(BuildContext context, String productId) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => ProductDetailSheet(productId: productId),
    );
  }
}

class ProductDetailSheet extends StatefulWidget {
  final String productId;
  const ProductDetailSheet({super.key, required this.productId});

  @override
  State<ProductDetailSheet> createState() => _ProductDetailSheetState();
}

class _ProductDetailSheetState extends State<ProductDetailSheet> {
  final _supabase = SupabaseManager().client;
  bool _isLoading = true;
  bool _isAdmin = false; // Tracks if current user is an admin
  Map<String, dynamic>? _product;
  Map<String, dynamic>? _nutritionFacts;
  Map<String, dynamic>? _category;

  // Sections State
  final Map<String, bool> _expandedSections = {
    'Macros': true,
    'Minerals': false,
    'Vitamins': false,
    'Supplements': false,
  };

  @override
  void initState() {
    super.initState();
    _loadProduct();
  }

  Future<void> _loadProduct() async {
    try {
      // 1. Fetch current user's role
      final currentUser = _supabase.auth.currentUser;
      if (currentUser != null) {
        final profile = await _supabase
            .from('profiles')
            .select('role')
            .eq('id', currentUser.id)
            .maybeSingle();

        if (profile != null && profile['role'] == 'admin') {
          _isAdmin = true;
        }
      }

      // 2. Fetch product data
      final response = await _supabase
          .from('products')
          .select('*, categories(*), nutrition_facts(*), profiles(role)')
          .eq('id', widget.productId)
          .single();

      if (mounted) {
        setState(() {
          _product = response;
          _category = response['categories'];
          final facts = response['nutrition_facts'];
          _nutritionFacts = (facts is List && facts.isNotEmpty) ? facts[0] : null;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // --- ICONS MAPPING ---
  IconData _getIconData(String? iconName) {
    switch (iconName) {
      case 'local_drink': return Icons.local_drink;
      case 'icecream': return Icons.icecream;
      case 'kitchen': return Icons.kitchen;
      case 'egg_alt': return Icons.egg_alt;
      case 'apple': return Icons.apple;
      case 'eco': return Icons.eco;
      case 'water_drop': return Icons.water_drop;
      case 'coffee': return Icons.coffee;
      case 'bolt': return Icons.bolt;
      case 'kebab_dining': return Icons.kebab_dining;
      case 'restaurant_menu': return Icons.restaurant_menu;
      case 'set_meal': return Icons.set_meal;
      case 'bakery_dining': return Icons.bakery_dining;
      case 'cake': return Icons.cake;
      case 'cookie': return Icons.cookie;
      case 'fastfood': return Icons.fastfood;
      case 'breakfast_dining': return Icons.breakfast_dining;
      case 'rice_bowl': return Icons.rice_bowl;
      case 'grain': return Icons.grain;
      case 'soup_kitchen': return Icons.soup_kitchen;
      case 'medication': return Icons.medication;
      default: return Icons.bolt;
    }
  }

  // --- LOGIC HELPERS ---
  String _formatVal(dynamic value) {
    if (value == null) return 'N/A';
    if (value is num) {
      if (value == 0) return '0'; // Explicitly return 0
      if (value % 1 == 0) return value.toInt().toString();
      return value.toStringAsFixed(1);
    }
    return value.toString();
  }

  bool _sectionHasData(Map<String, dynamic> n, List<String> keys) {
    for (var key in keys) {
      if (n[key] != null) return true; // Show if not null (even if 0)
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Container(
        height: 400,
        decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(30))
        ),
        child: const Center(child: CupertinoActivityIndicator(radius: 15)),
      );
    }

    // --- STRICT DATABASE CHECK FOR SCORE ---
    final double? score = _product!['nutribytes_score'] != null
        ? (_product!['nutribytes_score'] is int ? (_product!['nutribytes_score'] as int).toDouble() : _product!['nutribytes_score'] as double)
        : null; // No fallback calculation!

    return Container(
      height: MediaQuery.of(context).size.height * 0.92,
      decoration: const BoxDecoration(
        color: Color(0xFFFAFAFA),
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: Column(
        children: [
          _buildDragHandle(),
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
              child: Column(
                children: [
                  _buildHeader(score),
                  const SizedBox(height: 24),

                  if (_nutritionFacts != null)
                    _buildScoreCard(score, _nutritionFacts!)
                  else
                    _buildScoreCard(score, {}),

                  const SizedBox(height: 24),

                  if (_nutritionFacts != null) _buildMacroSummary(_nutritionFacts!),
                  const SizedBox(height: 30),

                  if (_nutritionFacts != null) _buildSmartNutritionList(_nutritionFacts!),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDragHandle() {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 12),
      width: 40, height: 4,
      decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
    );
  }

  Widget _buildHeader(double? score) {
    // --- UPDATED VERIFICATION CHECK ---
    // Only show "Verified" if the 'is_verified' boolean in the DB is explicitly true
    final bool isVerified = _product!['is_verified'] == true;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Hero(
          tag: 'product_${_product!['id']}',
          child: Container(
            width: 90, height: 90,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: _product!['image_url'] != null
                  ? Image.network(_product!['image_url'], fit: BoxFit.cover)
                  : const Icon(Icons.fastfood, color: Colors.grey),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _product!['name'] ?? 'Unknown',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, height: 1.1, letterSpacing: -0.5),
              ),
              const SizedBox(height: 8),
              Text(
                  _product!['brand'] ?? 'Generic',
                  style: TextStyle(color: Colors.grey.shade500, fontSize: 15, fontWeight: FontWeight.w500)
              ),
              const SizedBox(height: 6),
              if (isVerified)
                Row(
                  children: [
                    const Icon(Icons.verified, color: Color(0xFF007AFF), size: 14),
                    const SizedBox(width: 4),
                    Text("Verified", style: TextStyle(color: Colors.grey.shade500, fontSize: 12, fontWeight: FontWeight.w500)),
                  ],
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: Colors.orange.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.groups_rounded, size: 12, color: Colors.orange),
                      SizedBox(width: 4),
                      Text("Community Added", style: TextStyle(color: Colors.orange, fontSize: 11, fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
            ],
          ),
        ),
        // --- COLONNE POUR LES BOUTONS ---
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!isVerified || _isAdmin) ...[
              _buildGlassBtn(
                  _isAdmin && isVerified ? Icons.admin_panel_settings : Icons.edit_outlined, // Visual cue for admins editing verified stuff
                  _isAdmin && isVerified ? Colors.blueAccent : Colors.black87,
                      () async {
                    final result = await Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => EditProductScreen(productId: widget.productId))
                    );
                    if (result == true) {
                      setState(() => _isLoading = true);
                      _loadProduct();
                    }
                  }
              ),
              const SizedBox(height: 12),
            ],
            _buildGlassBtn(
                Icons.flag_outlined,
                Colors.redAccent,
                    () => Navigator.push(context, MaterialPageRoute(builder: (_) => ReportScreen(productId: widget.productId)))
            ),
          ],
        ),
      ],
    );
  }

  // --- SCORE CARD ---
  Widget _buildScoreCard(double? score, Map<String, dynamic> n) {
    String verdict;
    IconData verdictIcon;
    Color cardColor;
    String displayScore;

    if (score == null) {
      verdict = "INCOMPLETE";
      verdictIcon = Icons.help_outline_rounded;
      cardColor = Colors.grey.shade600;
      displayScore = "N/A";
    } else {
      verdict = score >= 7.0 ? "BUY" : (score >= 4.0 ? "OKAY" : "AVOID");
      verdictIcon = score >= 7.0 ? Icons.check_circle : (score >= 4.0 ? Icons.remove_circle : Icons.cancel);
      cardColor = score >= 7.0 ? const Color(0xFF34C759) : (score >= 4.0 ? const Color(0xFFFF9500) : const Color(0xFFFF3B30));
      displayScore = _formatVal(score);
    }

    IconData categoryIcon = _category != null ? _getIconData(_category!['icon']) : Icons.bolt;
    String categoryName = _category != null ? _category!['name'] : "General";

    return Container(
      height: 180,
      clipBehavior: Clip.hardEdge,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [cardColor.withOpacity(0.85), cardColor],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: cardColor.withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 8))],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -20,
            bottom: -30,
            child: Icon(categoryIcon, size: 160, color: Colors.white.withOpacity(0.15)),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Row(
                        children: [
                          Icon(Icons.bolt_rounded, color: Colors.white, size: 18),
                          SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              "NUTRIBYTES SCORE",
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.5),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(12)),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(verdictIcon, color: Colors.white, size: 14),
                          const SizedBox(width: 4),
                          Text(verdict, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w900)),
                        ],
                      ),
                    )
                  ],
                ),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(displayScore, style: const TextStyle(color: Colors.white, fontSize: 54, fontWeight: FontWeight.w900, height: 1)),
                          if (score != null)
                            const Padding(
                              padding: EdgeInsets.only(bottom: 8, left: 4),
                              child: Text("/ 10", style: TextStyle(color: Colors.white70, fontSize: 18, fontWeight: FontWeight.w600)),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: Colors.black.withOpacity(0.2), borderRadius: BorderRadius.circular(20)),
                      child: Row(
                        children: [
                          Icon(categoryIcon, size: 12, color: Colors.white.withOpacity(0.9)),
                          const SizedBox(width: 4),
                          Text(categoryName, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMacroSummary(Map<String, dynamic> n) {
    bool per100 = n['per_100'] ?? false;
    String unit = n['serving_unit'] ?? 'g';
    dynamic servingVal = n['serving_value'];

    String? headerText;

    if (per100) {
      headerText = "Per 100${unit == 'ml' ? 'ml' : 'g'}";
    }
    else if (servingVal != null) {
      headerText = "Per ${_formatVal(servingVal)} $unit";
    }

    IconData displayIcon = per100 ? Icons.scale_rounded : Icons.restaurant_menu_rounded;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 15, offset: const Offset(0, 5))],
      ),
      child: Column(
        children: [
          if (headerText != null) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(displayIcon, size: 16, color: const Color(0xFF00bf63)),
                const SizedBox(width: 8),
                Text(
                    headerText,
                    style: const TextStyle(color: Color(0xFF1C1C1E), fontSize: 14, fontWeight: FontWeight.w700)
                ),
              ],
            ),
            const SizedBox(height: 16),
            Divider(height: 1, color: Colors.grey.shade100),
            const SizedBox(height: 16),
          ],

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildMacroItem("Calories", _formatVal(n['calories']), "kcal", Colors.grey.shade800),
              _buildVerticalDivider(),
              _buildMacroItem("Protein", _formatVal(n['protein_g']), "g", const Color(0xFF34C759)),
              _buildVerticalDivider(),
              _buildMacroItem("Carbs", _formatVal(n['total_carbs_g']), "g", Colors.blue),
              _buildVerticalDivider(),
              _buildMacroItem("Fat", _formatVal(n['total_fat_g']), "g", Colors.orange),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSmartNutritionList(Map<String, dynamic> n) {
    final mineralKeys = ['sodium_mg', 'potassium_mg', 'calcium_mg', 'magnesium_mg', 'iron_mg', 'zinc_mg'];
    final vitaminKeys = ['vitamin_a_mcg', 'vitamin_c_mg', 'vitamin_d_mcg', 'vitamin_e_mg', 'vitamin_k_mcg', 'vitamin_b6_mg', 'vitamin_b12_mcg', 'folate_mcg'];
    final suppKeys = ['creatine_g', 'beta_alanine_g', 'bcaa_g', 'taurine_mg', 'l_carnitine_mg', 'alcohol_g', 'caffeine_mg'];

    return Column(
      children: [
        _buildSection("Detailed Macros", "Macros", [
          _buildRow("Dietary Fiber", n['dietary_fiber_g'], "g"),
          _buildRow("Total Sugars", n['total_sugars_g'], "g", isWarning: (n['total_sugars_g'] ?? 0) > 15),
          _buildRow("Added Sugars", n['added_sugars_g'], "g"),
          _buildRow("Saturated Fat", n['saturated_fat_g'], "g", isWarning: (n['saturated_fat_g'] ?? 0) > 8),
          _buildRow("Trans Fat", n['trans_fat_g'], "g", isWarning: (n['trans_fat_g'] ?? 0) > 0),
          _buildRow("Cholesterol", n['cholesterol_mg'], "mg"),
        ]),

        if (_sectionHasData(n, mineralKeys)) ...[
          const SizedBox(height: 16),
          _buildSection("Minerals", "Minerals", [
            _buildRow("Sodium", n['sodium_mg'], "mg", isWarning: (n['sodium_mg'] ?? 0) > 500),
            _buildRow("Potassium", n['potassium_mg'], "mg"),
            _buildRow("Calcium", n['calcium_mg'], "mg"),
            _buildRow("Magnesium", n['magnesium_mg'], "mg"),
            _buildRow("Iron", n['iron_mg'], "mg"),
            _buildRow("Zinc", n['zinc_mg'], "mg"),
          ]),
        ],

        if (_sectionHasData(n, vitaminKeys)) ...[
          const SizedBox(height: 16),
          _buildSection("Vitamins", "Vitamins", [
            _buildRow("Vitamin A", n['vitamin_a_mcg'], "mcg"),
            _buildRow("Vitamin C", n['vitamin_c_mg'], "mg"),
            _buildRow("Vitamin D", n['vitamin_d_mcg'], "mcg"),
            _buildRow("Vitamin E", n['vitamin_e_mg'], "mg"),
            _buildRow("Vitamin K", n['vitamin_k_mcg'], "mcg"),
            _buildRow("Vitamin B6", n['vitamin_b6_mg'], "mg"),
            _buildRow("Vitamin B12", n['vitamin_b12_mcg'], "mcg"),
            _buildRow("Folate", n['folate_mcg'], "mcg"),
          ]),
        ],

        if (_sectionHasData(n, suppKeys)) ...[
          const SizedBox(height: 16),
          _buildSection("Supplements & Other", "Supplements", [
            _buildRow("Creatine", n['creatine_g'], "g"),
            _buildRow("Beta Alanine", n['beta_alanine_g'], "g"),
            _buildRow("BCAA", n['bcaa_g'], "g"),
            _buildRow("Taurine", n['taurine_mg'], "mg"),
            _buildRow("L-Carnitine", n['l_carnitine_mg'], "mg"),
            _buildRow("Caffeine", n['caffeine_mg'], "mg"),
            _buildRow("Alcohol", n['alcohol_g'], "g"),
          ]),
        ]
      ],
    );
  }

  // --- WIDGETS ---
  Widget _buildSection(String title, String key, List<Widget> children) {
    bool isExpanded = _expandedSections[key] ?? false;
    final visibleChildren = children.where((c) => c is! SizedBox).toList();
    if (visibleChildren.isEmpty) return const SizedBox();

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () => setState(() => _expandedSections[key] = !isExpanded),
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  Icon(isExpanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded, color: Colors.grey),
                ],
              ),
            ),
          ),
          if (isExpanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Column(children: visibleChildren),
            ),
        ],
      ),
    );
  }

  Widget _buildRow(String label, dynamic value, String unit, {bool isWarning = false}) {
    if (value == null) return const SizedBox();

    String displayVal = _formatVal(value);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 15, color: Colors.black87)),
          Row(
            children: [
              Text("$displayVal $unit", style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: isWarning ? Colors.redAccent : Colors.black)),
              if (isWarning) const Padding(padding: EdgeInsets.only(left: 6), child: Icon(Icons.warning_amber_rounded, size: 16, color: Colors.redAccent)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMacroItem(String label, String val, String unit, Color color) {
    return Column(
      children: [
        Text(val, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: color)),
        Text(unit, style: TextStyle(fontSize: 12, color: color.withOpacity(0.6), fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(label, style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
      ],
    );
  }

  Widget _buildGlassBtn(IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Icon(icon, color: color, size: 20),
      ),
    );
  }

  Widget _buildVerticalDivider() {
    return Container(height: 30, width: 1, color: Colors.grey.shade200);
  }
}