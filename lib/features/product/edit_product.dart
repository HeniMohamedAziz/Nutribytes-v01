import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:image_picker/image_picker.dart';
import 'package:nutribytev01/supabase/supabase_init.dart';

class EditProductScreen extends StatefulWidget {
  final String productId;

  const EditProductScreen({super.key, required this.productId});

  @override
  State<EditProductScreen> createState() => _EditProductScreenState();
}

class _EditProductScreenState extends State<EditProductScreen> {
  final _supabase = SupabaseManager().client;
  final _formKey = GlobalKey<FormState>();

  // --- IMAGE STATE ---
  File? _imageFile;
  String? _existingImageUrl;
  final ImagePicker _picker = ImagePicker();

  // --- THEME ---
  final Color kPrimaryGreen = const Color(0xFF00bf63);
  final Color kBackground = const Color(0xFFF9FAFB);
  final Color kCardColor = Colors.white;
  final Color kAppBarColor = Colors.grey.shade50;

  // --- CONTROLLERS (Strictly matching DB schema) ---
  final _barcodeController = TextEditingController();
  final _nameController = TextEditingController();
  final _brandController = TextEditingController();

  final _servingValueController = TextEditingController();
  final _caloriesController = TextEditingController();
  final _proteinController = TextEditingController();
  final _carbsController = TextEditingController();
  final _fatController = TextEditingController();

  final _fiberController = TextEditingController();
  final _sugarsController = TextEditingController();
  final _addedSugarsController = TextEditingController();
  final _saturatedFatController = TextEditingController();
  final _transFatController = TextEditingController();
  final _cholesterolController = TextEditingController();

  final _sodiumController = TextEditingController();
  final _potassiumController = TextEditingController();
  final _calciumController = TextEditingController();
  final _magnesiumController = TextEditingController();
  final _ironController = TextEditingController();
  final _zincController = TextEditingController();

  final _vitaminAController = TextEditingController();
  final _vitaminCController = TextEditingController();
  final _vitaminDController = TextEditingController();
  final _vitaminEController = TextEditingController();
  final _vitaminKController = TextEditingController();
  final _vitaminB6Controller = TextEditingController();
  final _vitaminB12Controller = TextEditingController();
  final _folateController = TextEditingController();

  final _creatineController = TextEditingController();
  final _betaAlanineController = TextEditingController();
  final _bcaaController = TextEditingController();
  final _taurineController = TextEditingController();
  final _lCarnitineController = TextEditingController();
  final _alcoholController = TextEditingController();
  final _caffeineController = TextEditingController();

  // State variables
  String? _selectedCategoryId;
  List<Map<String, dynamic>> _categories = [];
  bool _categoriesLoaded = false;
  String _servingUnit = 'g';
  bool _per100 = false;
  bool _isLoading = true;
  bool _isSaving = false;
  bool _hasExistingNutrition = false; // Tracks if we need to INSERT or UPDATE nutrition

  final List<String> _servingUnits = [
    'g', 'ml', 'tbsp', 'tsp', 'scoop', 'piece', 'capsule', 'tablet'
  ];

  @override
  void initState() {
    super.initState();
    _loadCategories();
    _loadProduct();
  }

  @override
  void dispose() {
    _barcodeController.dispose();
    _nameController.dispose();
    _brandController.dispose();
    _servingValueController.dispose();
    _caloriesController.dispose();
    _proteinController.dispose();
    _carbsController.dispose();
    _fatController.dispose();
    _saturatedFatController.dispose();
    _fiberController.dispose();
    _sugarsController.dispose();
    _addedSugarsController.dispose();
    _transFatController.dispose();
    _cholesterolController.dispose();
    _sodiumController.dispose();
    _potassiumController.dispose();
    _calciumController.dispose();
    _magnesiumController.dispose();
    _ironController.dispose();
    _zincController.dispose();
    _vitaminAController.dispose();
    _vitaminCController.dispose();
    _vitaminDController.dispose();
    _vitaminEController.dispose();
    _vitaminKController.dispose();
    _vitaminB6Controller.dispose();
    _vitaminB12Controller.dispose();
    _folateController.dispose();
    _creatineController.dispose();
    _betaAlanineController.dispose();
    _bcaaController.dispose();
    _taurineController.dispose();
    _lCarnitineController.dispose();
    _alcoholController.dispose();
    _caffeineController.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    try {
      final response = await _supabase.from('categories').select('id, name').order('name');
      if (mounted) {
        setState(() {
          _categories = List<Map<String, dynamic>>.from(response);
          _categoriesLoaded = true;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _categoriesLoaded = true);
    }
  }

  Future<void> _loadProduct() async {
    try {
      final response = await _supabase
          .from('products')
          .select('*, nutrition_facts (*)')
          .eq('id', widget.productId)
          .single();

      final product = response;
      final nutritionList = response['nutrition_facts'];
      final nutrition = nutritionList is List && nutritionList.isNotEmpty ? nutritionList[0] : null;

      if (mounted) {
        _existingImageUrl = product['image_url'];
        _barcodeController.text = product['barcode'] ?? '';
        _nameController.text = product['name'] ?? '';
        _brandController.text = product['brand'] ?? '';
        _selectedCategoryId = product['category_id'];

        if (nutrition != null) {
          _hasExistingNutrition = true;
          _servingValueController.text = nutrition['serving_value']?.toString() ?? '';
          _servingUnit = nutrition['serving_unit'] ?? 'g';
          _per100 = nutrition['per_100'] ?? false;
          _caloriesController.text = nutrition['calories']?.toString() ?? '';
          _proteinController.text = nutrition['protein_g']?.toString() ?? '';
          _carbsController.text = nutrition['total_carbs_g']?.toString() ?? '';
          _fatController.text = nutrition['total_fat_g']?.toString() ?? '';
          _saturatedFatController.text = nutrition['saturated_fat_g']?.toString() ?? '';
          _fiberController.text = nutrition['dietary_fiber_g']?.toString() ?? '';
          _sugarsController.text = nutrition['total_sugars_g']?.toString() ?? '';
          _addedSugarsController.text = nutrition['added_sugars_g']?.toString() ?? '';
          _transFatController.text = nutrition['trans_fat_g']?.toString() ?? '';
          _cholesterolController.text = nutrition['cholesterol_mg']?.toString() ?? '';
          _sodiumController.text = nutrition['sodium_mg']?.toString() ?? '';
          _potassiumController.text = nutrition['potassium_mg']?.toString() ?? '';
          _calciumController.text = nutrition['calcium_mg']?.toString() ?? '';
          _magnesiumController.text = nutrition['magnesium_mg']?.toString() ?? '';
          _ironController.text = nutrition['iron_mg']?.toString() ?? '';
          _zincController.text = nutrition['zinc_mg']?.toString() ?? '';
          _vitaminAController.text = nutrition['vitamin_a_mcg']?.toString() ?? '';
          _vitaminCController.text = nutrition['vitamin_c_mg']?.toString() ?? '';
          _vitaminDController.text = nutrition['vitamin_d_mcg']?.toString() ?? '';
          _vitaminEController.text = nutrition['vitamin_e_mg']?.toString() ?? '';
          _vitaminKController.text = nutrition['vitamin_k_mcg']?.toString() ?? '';
          _vitaminB6Controller.text = nutrition['vitamin_b6_mg']?.toString() ?? '';
          _vitaminB12Controller.text = nutrition['vitamin_b12_mcg']?.toString() ?? '';
          _folateController.text = nutrition['folate_mcg']?.toString() ?? '';
          _creatineController.text = nutrition['creatine_g']?.toString() ?? '';
          _betaAlanineController.text = nutrition['beta_alanine_g']?.toString() ?? '';
          _bcaaController.text = nutrition['bcaa_g']?.toString() ?? '';
          _taurineController.text = nutrition['taurine_mg']?.toString() ?? '';
          _lCarnitineController.text = nutrition['l_carnitine_mg']?.toString() ?? '';
          _alcoholController.text = nutrition['alcohol_g']?.toString() ?? '';
          _caffeineController.text = nutrition['caffeine_mg']?.toString() ?? '';
        }
        setState(() => _isLoading = false);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showError('Error loading product: $e');
      }
    }
  }

  double? _parseDouble(String text) {
    if (text.trim().isEmpty) return null;
    String cleaned = text.trim().replaceAll(',', '.');
    return double.tryParse(cleaned);
  }

  Future<void> _pickImage(ImageSource source) async {
    final XFile? picked = await _picker.pickImage(source: source, maxWidth: 800, imageQuality: 80);
    if (picked != null) setState(() => _imageFile = File(picked.path));
  }

  Future<void> _updateProduct() async {
    if (!_formKey.currentState!.validate() || _selectedCategoryId == null) {
      _showError('Please fill in all required fields (Name, Category, Calories).');
      return;
    }

    setState(() => _isSaving = true);

    try {
      // Handle optional new image upload
      if (_imageFile != null) {
        final String fileExt = _imageFile!.path.split('.').last;
        final path = 'product_images/${widget.productId}_${DateTime.now().millisecondsSinceEpoch}.$fileExt';
        await _supabase.storage.from('products').upload(path, _imageFile!);
        _existingImageUrl = _supabase.storage.from('products').getPublicUrl(path);
      }

      final productData = {
        'name': _nameController.text.trim(),
        'brand': _brandController.text.trim().isEmpty ? null : _brandController.text.trim(),
        'category_id': _selectedCategoryId,
        'image_url': _existingImageUrl,
        'updated_at': DateTime.now().toIso8601String(),
      };

      await _supabase.from('products').update(productData).eq('id', widget.productId);

      final nutritionData = {
        'serving_value': _parseDouble(_servingValueController.text),
        'serving_unit': _servingUnit,
        'per_100': _per100,
        'calories': _parseDouble(_caloriesController.text),
        'protein_g': _parseDouble(_proteinController.text),
        'total_carbs_g': _parseDouble(_carbsController.text),
        'total_fat_g': _parseDouble(_fatController.text),
        'saturated_fat_g': _parseDouble(_saturatedFatController.text),
        'dietary_fiber_g': _parseDouble(_fiberController.text),
        'total_sugars_g': _parseDouble(_sugarsController.text),
        'added_sugars_g': _parseDouble(_addedSugarsController.text),
        'trans_fat_g': _parseDouble(_transFatController.text),
        'cholesterol_mg': _parseDouble(_cholesterolController.text),
        'sodium_mg': _parseDouble(_sodiumController.text),
        'potassium_mg': _parseDouble(_potassiumController.text),
        'calcium_mg': _parseDouble(_calciumController.text),
        'magnesium_mg': _parseDouble(_magnesiumController.text),
        'iron_mg': _parseDouble(_ironController.text),
        'zinc_mg': _parseDouble(_zincController.text),
        'vitamin_a_mcg': _parseDouble(_vitaminAController.text),
        'vitamin_c_mg': _parseDouble(_vitaminCController.text),
        'vitamin_d_mcg': _parseDouble(_vitaminDController.text),
        'vitamin_e_mg': _parseDouble(_vitaminEController.text),
        'vitamin_k_mcg': _parseDouble(_vitaminKController.text),
        'vitamin_b6_mg': _parseDouble(_vitaminB6Controller.text),
        'vitamin_b12_mcg': _parseDouble(_vitaminB12Controller.text),
        'folate_mcg': _parseDouble(_folateController.text),
        'creatine_g': _parseDouble(_creatineController.text),
        'beta_alanine_g': _parseDouble(_betaAlanineController.text),
        'bcaa_g': _parseDouble(_bcaaController.text),
        'taurine_mg': _parseDouble(_taurineController.text),
        'l_carnitine_mg': _parseDouble(_lCarnitineController.text),
        'alcohol_g': _parseDouble(_alcoholController.text),
        'caffeine_mg': _parseDouble(_caffeineController.text),
        'updated_at': DateTime.now().toIso8601String(),
      };

      if (_hasExistingNutrition) {
        await _supabase.from('nutrition_facts').update(nutritionData).eq('product_id', widget.productId);
      } else {
        nutritionData['product_id'] = widget.productId;
        await _supabase.from('nutrition_facts').insert(nutritionData);
        _hasExistingNutrition = true;
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: const Text('Product updated successfully'), backgroundColor: kPrimaryGreen));
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) _showError('Error updating product: $e');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.redAccent));
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: kBackground,
        appBar: AppBar(backgroundColor: kAppBarColor, elevation: 0),
        body: Center(child: CircularProgressIndicator(color: kPrimaryGreen)),
      );
    }

    return Scaffold(
      backgroundColor: kBackground,
      appBar: AppBar(
        title: const Text('Edit Product', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w800, fontSize: 18)),
        backgroundColor: kAppBarColor,
        scrolledUnderElevation: 0,
        elevation: 0,
        centerTitle: true,
        leadingWidth: 70,
        leading: Center(
          child: GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 38, height: 38,
              decoration: BoxDecoration(color: Colors.black.withOpacity(0.05), shape: BoxShape.circle),
              child: const Icon(Icons.close, color: Colors.black87, size: 20),
            ),
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: _isSaving
                ? SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2, color: kPrimaryGreen))
                : GestureDetector(
              onTap: _updateProduct,
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: kPrimaryGreen, shape: BoxShape.circle),
                child: const Icon(Icons.check, color: Colors.white, size: 20),
              ),
            ),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(0, 24, 0, 40),
          children: [
            _buildSectionHeader("Product Appearance"),
            _buildPhotoCard(),
            const SizedBox(height: 32),

            _buildSectionHeader("Product Info"),
            _buildCard([
              _buildTextField("Barcode", _barcodeController, icon: Icons.qr_code_rounded, readOnly: true),
              const Divider(height: 32),
              _buildTextField("Product Name", _nameController, isRequired: true, icon: Icons.edit_outlined),
              const Divider(height: 32),
              _buildTextField("Brand", _brandController, icon: Icons.branding_watermark_outlined),
              const Divider(height: 32),
              _buildCategoryDropdown(),
            ]),

            const SizedBox(height: 32),

            _buildSectionHeader("Serving Size"),
            _buildCard([
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text("Per 100g / 100ml", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  CupertinoSwitch(
                    value: _per100,
                    activeColor: kPrimaryGreen,
                    trackColor: Colors.grey.shade200,
                    onChanged: (v) => setState(() => _per100 = v),
                  ),
                ],
              ),
              if (!_per100) ...[
                const Divider(height: 32),
                Row(
                  children: [
                    Expanded(flex: 2, child: _buildTextField("Amount", _servingValueController, isNumber: true, hint: "e.g. 30")),
                    const SizedBox(width: 16),
                    Expanded(flex: 1, child: _buildUnitDropdown()),
                  ],
                ),
              ],
            ]),

            const SizedBox(height: 32),

            _buildSectionHeader("Macronutrients"),
            _buildCard([
              _buildMacroRow("Calories", _caloriesController, "kcal", Colors.black, isEssential: true, isRequired: true),
              const Divider(height: 32),
              _buildMacroRow("Protein", _proteinController, "g", kPrimaryGreen, isEssential: true),
              const Divider(height: 32),
              _buildMacroRow("Carbs", _carbsController, "g", Colors.blue),
              const Divider(height: 32),
              _buildMacroRow("Fat", _fatController, "g", Colors.orange),
            ]),

            const SizedBox(height: 32),

            _buildSectionHeader("Detailed Breakdown"),
            _buildCard([
              _buildTextField("Fiber (g)", _fiberController, isNumber: true),
              const Divider(height: 32),
              _buildTextField("Total Sugars (g)", _sugarsController, isNumber: true, isEssential: true),
              const Divider(height: 32),
              _buildTextField("Added Sugars (g)", _addedSugarsController, isNumber: true),
              const Divider(height: 32),
              _buildTextField("Saturated Fat (g)", _saturatedFatController, isNumber: true, isEssential: true),
              const Divider(height: 32),
              _buildTextField("Trans Fat (g)", _transFatController, isNumber: true),
              const Divider(height: 32),
              _buildTextField("Cholesterol (mg)", _cholesterolController, isNumber: true),
            ]),

            const SizedBox(height: 32),

            _buildSectionHeader("Minerals"),
            _buildCard([
              _buildTextField("Sodium (mg)", _sodiumController, isNumber: true),
              const Divider(height: 32),
              _buildTextField("Potassium (mg)", _potassiumController, isNumber: true),
              const Divider(height: 32),
              _buildTextField("Calcium (mg)", _calciumController, isNumber: true),
              const Divider(height: 32),
              _buildTextField("Magnesium (mg)", _magnesiumController, isNumber: true),
              const Divider(height: 32),
              _buildTextField("Iron (mg)", _ironController, isNumber: true),
              const Divider(height: 32),
              _buildTextField("Zinc (mg)", _zincController, isNumber: true),
            ]),

            const SizedBox(height: 32),

            _buildSectionHeader("Vitamins"),
            _buildCard([
              _buildTextField("Vitamin A (mcg)", _vitaminAController, isNumber: true),
              const Divider(height: 32),
              _buildTextField("Vitamin C (mg)", _vitaminCController, isNumber: true),
              const Divider(height: 32),
              _buildTextField("Vitamin D (mcg)", _vitaminDController, isNumber: true),
              const Divider(height: 32),
              _buildTextField("Vitamin E (mg)", _vitaminEController, isNumber: true),
              const Divider(height: 32),
              _buildTextField("Vitamin K (mcg)", _vitaminKController, isNumber: true),
              const Divider(height: 32),
              _buildTextField("Vitamin B6 (mg)", _vitaminB6Controller, isNumber: true),
              const Divider(height: 32),
              _buildTextField("Vitamin B12 (mcg)", _vitaminB12Controller, isNumber: true),
              const Divider(height: 32),
              _buildTextField("Folate (mcg)", _folateController, isNumber: true),
            ]),

            const SizedBox(height: 32),

            _buildSectionHeader("Supplements & Other"),
            _buildCard([
              _buildTextField("Creatine (g)", _creatineController, isNumber: true),
              const Divider(height: 32),
              _buildTextField("Beta Alanine (g)", _betaAlanineController, isNumber: true),
              const Divider(height: 32),
              _buildTextField("BCAA (g)", _bcaaController, isNumber: true),
              const Divider(height: 32),
              _buildTextField("Taurine (mg)", _taurineController, isNumber: true),
              const Divider(height: 32),
              _buildTextField("L-Carnitine (mg)", _lCarnitineController, isNumber: true),
              const Divider(height: 32),
              _buildTextField("Caffeine (mg)", _caffeineController, isNumber: true),
              const Divider(height: 32),
              _buildTextField("Alcohol (g)", _alcoholController, isNumber: true),
            ]),

            const SizedBox(height: 50),

            _buildScoreNotice(),

            const SizedBox(height: 24),
            _buildCommunityNotice(),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  // WIDGET HELPERS

  Widget _buildPhotoCard() {
    ImageProvider? imageProvider;
    if (_imageFile != null) {
      imageProvider = FileImage(_imageFile!);
    } else if (_existingImageUrl != null && _existingImageUrl!.isNotEmpty) {
      imageProvider = NetworkImage(_existingImageUrl!);
    }

    return GestureDetector(
      onTap: _showPremiumPicker,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20),
        height: 200,
        width: double.infinity,
        decoration: BoxDecoration(
          color: kCardColor,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 12, offset: const Offset(0, 4))],
          image: imageProvider != null
              ? DecorationImage(
            image: imageProvider,
            fit: BoxFit.cover,
          )
              : null,
        ),
        child: imageProvider == null
            ? Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: kPrimaryGreen.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.add_a_photo_rounded, color: kPrimaryGreen, size: 36),
            ),
            const SizedBox(height: 12),
            const Text("Upload Product Photo", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.black87)),
            const SizedBox(height: 4),
            Text("Tap to select an image", style: TextStyle(fontSize: 13, color: Colors.grey.shade500)),
          ],
        )
            : Stack(
          children: [
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withOpacity(0.4),
                    Colors.transparent,
                    Colors.transparent,
                  ],
                ),
              ),
            ),
            Positioned(
              top: 16,
              right: 16,
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.9),
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 8)],
                ),
                child: const Icon(Icons.edit_rounded, color: Colors.black87, size: 20),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 28, bottom: 12),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(color: Colors.black87, fontSize: 13, fontWeight: FontWeight.w900, letterSpacing: 1.0),
      ),
    );
  }

  Widget _buildCard(List<Widget> children) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: kCardColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Column(children: children),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller, {bool isNumber = false, bool isRequired = false, String? hint, IconData? icon, bool readOnly = false, bool isEssential = false}) {
    return _NutriTextField(label: label, controller: controller, isNumber: isNumber, isRequired: isRequired, hint: hint, icon: icon, readOnly: readOnly, isEssential: isEssential);
  }

  Widget _buildMacroRow(String label, TextEditingController controller, String unit, Color color, {bool isEssential = false, bool isRequired = false}) {
    return _NutriMacroRow(label: label, controller: controller, unit: unit, color: color, isEssential: isEssential, isRequired: isRequired);
  }

  Widget _buildCategoryDropdown() {
    return Row(
      children: [
        Icon(Icons.category_outlined, size: 22, color: Colors.grey.shade400),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("Category", style: TextStyle(fontSize: 13, color: Colors.grey, fontWeight: FontWeight.w600)),
              DropdownButtonFormField<String>(
                value: _selectedCategoryId,
                hint: Text(
                    "Select Category (Required)",
                    style: TextStyle(color: Colors.red.shade200, fontSize: 16, fontWeight: FontWeight.w600)
                ),
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(vertical: 8),
                  isDense: true,
                ),
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.black87),
                icon: const Icon(Icons.keyboard_arrow_down, color: Colors.grey),
                items: _categories.map((c) => DropdownMenuItem(
                    value: c['id'].toString(),
                    child: Text(c['name'])
                )).toList(),
                onChanged: (v) => setState(() => _selectedCategoryId = v),
                validator: (value) => value == null ? '' : null,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildUnitDropdown() {
    return DropdownButtonFormField<String>(
      value: _servingUnit,
      decoration: const InputDecoration(
        labelText: 'Unit',
        labelStyle: TextStyle(fontSize: 12, color: Colors.grey),
        border: InputBorder.none,
        contentPadding: EdgeInsets.zero,
        isDense: true,
      ),
      items: _servingUnits.map((u) => DropdownMenuItem(value: u, child: Text(u, style: const TextStyle(fontWeight: FontWeight.bold)))).toList(),
      onChanged: (v) => setState(() => _servingUnit = v!),
    );
  }

  Widget _buildScoreNotice() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: kPrimaryGreen.withOpacity(0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: kPrimaryGreen.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: kPrimaryGreen.withOpacity(0.2), blurRadius: 8)],
            ),
            child: Icon(Icons.bolt_rounded, color: kPrimaryGreen, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Why Score Essential?", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.black87)),
                const SizedBox(height: 4),
                Text("Fields marked with the essential badge are strictly required to calculate the NutriBytes Score for this product.", style: TextStyle(fontSize: 12, color: Colors.grey.shade700, height: 1.4)),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildCommunityNotice() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [kPrimaryGreen.withOpacity(0.1), kPrimaryGreen.withOpacity(0.02)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: kPrimaryGreen.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: kPrimaryGreen.withOpacity(0.2), blurRadius: 10)],
            ),
            child: Icon(Icons.favorite_rounded, color: kPrimaryGreen, size: 28),
          ),
          const SizedBox(height: 16),
          const Text("Fuel the Community", style: TextStyle(color: Colors.black87, fontSize: 16, fontWeight: FontWeight.w800, letterSpacing: 0.5)),
          const SizedBox(height: 8),
          Text(
            "Thank you for sharing! The nutritional data you provide helps everyone in the NutriBytes family make better, cleaner fuel choices.",
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey.shade600, fontSize: 13, height: 1.5, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  void _showPremiumPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade200, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 24),
            const Text("Upload Product Image", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildPickerOption(Icons.camera_alt_rounded, "Camera", () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.camera);
                }),
                _buildPickerOption(Icons.photo_library_rounded, "Gallery", () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.gallery);
                }),
              ],
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildPickerOption(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: kPrimaryGreen.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: kPrimaryGreen, size: 28),
          ),
          const SizedBox(height: 8),
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

// FOCUS-AWARE WIDGETS

class _NutriTextField extends StatefulWidget {
  final String label;
  final TextEditingController controller;
  final bool isNumber, isRequired, readOnly, isEssential;
  final String? hint;
  final IconData? icon;

  const _NutriTextField({super.key, required this.label, required this.controller, this.isNumber = false, this.isRequired = false, this.hint, this.icon, this.readOnly = false, this.isEssential = false});

  @override
  State<_NutriTextField> createState() => _NutriTextFieldState();
}

class _NutriTextFieldState extends State<_NutriTextField> {
  final FocusNode _focusNode = FocusNode();
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() { setState(() => _isFocused = _focusNode.hasFocus); });
  }

  @override
  void dispose() { _focusNode.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    Color iconColor = widget.readOnly ? Colors.grey.shade300 : (_isFocused ? const Color(0xFF00bf63) : Colors.grey.shade400);
    return Row(
      children: [
        if (widget.icon != null) ...[Icon(widget.icon, size: 22, color: iconColor), const SizedBox(width: 16)],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(widget.label, style: const TextStyle(fontSize: 13, color: Colors.grey, fontWeight: FontWeight.w600)),
                  if (widget.isEssential) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFF00bf63).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Row(
                        children: const [
                          Icon(Icons.bolt_rounded, size: 10, color: Color(0xFF00bf63)),
                          Text(" SCORE ESSENTIAL", style: TextStyle(fontSize: 9, color: Color(0xFF00bf63), fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
              TextFormField(
                focusNode: _focusNode,
                controller: widget.controller,
                readOnly: widget.readOnly,
                keyboardType: widget.isNumber ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: widget.readOnly ? Colors.grey.shade400 : Colors.black87),
                decoration: InputDecoration(
                  hintText: widget.hint ?? (widget.isRequired ? "Required" : "0"),
                  hintStyle: TextStyle(color: widget.isRequired ? Colors.red.shade200 : Colors.grey.shade300),
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 8),
                  border: InputBorder.none,
                ),
                validator: widget.isRequired ? (v) => (v == null || v.trim().isEmpty) ? '' : null : null,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _NutriMacroRow extends StatefulWidget {
  final String label, unit;
  final TextEditingController controller;
  final Color color;
  final bool isEssential, isRequired;

  const _NutriMacroRow({super.key, required this.label, required this.controller, required this.unit, required this.color, this.isEssential = false, this.isRequired = false});

  @override
  State<_NutriMacroRow> createState() => _NutriMacroRowState();
}

class _NutriMacroRowState extends State<_NutriMacroRow> {
  final FocusNode _focusNode = FocusNode();
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() { setState(() => _isFocused = _focusNode.hasFocus); });
  }

  @override
  void dispose() { _focusNode.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(width: 10, height: 10, decoration: BoxDecoration(color: widget.color, shape: BoxShape.circle)),
            const SizedBox(width: 14),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.black87)),
                if (widget.isEssential) ...[
                  const SizedBox(height: 2),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                    decoration: BoxDecoration(
                      color: const Color(0xFF00bf63).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Row(
                      children: const [
                        Icon(Icons.bolt_rounded, size: 8, color: Color(0xFF00bf63)),
                        Text(" ESSENTIAL", style: TextStyle(fontSize: 8, color: Color(0xFF00bf63), fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
        Row(
          children: [
            SizedBox(
              width: 70,
              child: TextFormField(
                focusNode: _focusNode,
                controller: widget.controller,
                textAlign: TextAlign.end,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: _isFocused ? const Color(0xFF00bf63) : Colors.black),
                decoration: InputDecoration(
                    hintText: widget.isRequired ? "Req." : "0",
                    hintStyle: TextStyle(color: widget.isRequired ? Colors.red.shade200 : Colors.grey.shade300),
                    border: InputBorder.none,
                    isDense: true
                ),
                validator: widget.isRequired ? (v) => (v == null || v.trim().isEmpty) ? '' : null : null,
              ),
            ),
            const SizedBox(width: 6),
            Text(widget.unit, style: TextStyle(color: _isFocused ? const Color(0xFF00bf63) : Colors.grey.shade500, fontSize: 14, fontWeight: FontWeight.w600)),
          ],
        ),
      ],
    );
  }
}