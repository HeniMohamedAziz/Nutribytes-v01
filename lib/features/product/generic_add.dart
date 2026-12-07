import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:image_picker/image_picker.dart';
import 'package:nutribytev01/supabase/supabase_init.dart';
import 'package:path/path.dart' as p;

class GenericAddScreen extends StatefulWidget {
  const GenericAddScreen({super.key});

  @override
  State<GenericAddScreen> createState() => _GenericAddScreenState();
}

class _GenericAddScreenState extends State<GenericAddScreen> {
  final _supabase = SupabaseManager().client;
  final _formKey = GlobalKey<FormState>();
  File? _imageFile;
  final ImagePicker _picker = ImagePicker();
  bool _isSaving = false;

  // --- THEME ---
  static const Color kPrimaryGreen = Color(0xFF00bf63);
  static const Color kBackground = Color(0xFFFAFAFA);
  static const Color kCardColor = Colors.white;

  // --- CONTROLLERS ---
  final _nameController = TextEditingController();
  final _caloriesController = TextEditingController();
  final _proteinController = TextEditingController();
  final _carbsController = TextEditingController();
  final _fatController = TextEditingController();
  final _fiberController = TextEditingController();
  final _sugarsController = TextEditingController();
  final _servingValueController = TextEditingController(text: '100');

  String? _selectedCategoryId;
  List<Map<String, dynamic>> _categories = [];
  bool _categoriesLoaded = false;
  String _servingUnit = 'g';
  bool _per100 = true;

  final List<String> _servingUnits = ['g', 'ml', 'piece', 'cup', 'oz'];

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    try {
      final response = await _supabase.from('categories').select('id, name').order('name');
      setState(() {
        _categories = List<Map<String, dynamic>>.from(response);
        _categoriesLoaded = true;
      });
    } catch (e) {
      setState(() => _categoriesLoaded = true);
    }
  }

  double? _pD(String text) {
    if (text.trim().isEmpty) return null;
    String cleaned = text.trim().replaceAll(',', '.');
    return double.tryParse(cleaned);
  }

  Future<void> _pickImage(ImageSource source) async {
    final XFile? picked = await _picker.pickImage(source: source, maxWidth: 800, imageQuality: 80);
    if (picked != null) setState(() => _imageFile = File(picked.path));
  }

  Future<void> _saveProduct() async {
    if (!_formKey.currentState!.validate()) {
      _showError("Please enter a food name.");
      return;
    }
    setState(() => _isSaving = true);

    try {
      final userId = _supabase.auth.currentUser?.id;

      // 1. Insert Product (Generic)
      final product = await _supabase.from('products').insert({
        'name': _nameController.text.trim(),
        'brand': 'Generic',
        'product_type': 'generic',
        'category_id': _selectedCategoryId,
        'created_by': userId,
        'source': 'community',
      }).select('id').single();

      final pId = product['id'];

      // 2. Upload Photo
      if (_imageFile != null) {
        final ext = p.extension(_imageFile!.path);
        final path = 'product_images/$pId$ext';
        await _supabase.storage.from('products').upload(path, _imageFile!);
        final url = _supabase.storage.from('products').getPublicUrl(path);
        await _supabase.from('products').update({'image_url': url}).eq('id', pId);
      }

      // 3. Insert Nutrition
      await _supabase.from('nutrition_facts').insert({
        'product_id': pId,
        'serving_value': _pD(_servingValueController.text),
        'serving_unit': _servingUnit,
        'per_100': _per100,
        'calories': _pD(_caloriesController.text),
        'protein_g': _pD(_proteinController.text),
        'total_carbs_g': _pD(_carbsController.text),
        'total_fat_g': _pD(_fatController.text),
        'dietary_fiber_g': _pD(_fiberController.text),
        'total_sugars_g': _pD(_sugarsController.text),
      });

      // 4. Log Scan
      if (userId != null) {
        await _supabase.from('scan_history').insert({
          'user_id': userId,
          'product_id': pId,
          'scanned_at': DateTime.now().toIso8601String(),
        });
      }

      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) _showError("Error: $e");
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.redAccent));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackground,
      appBar: AppBar(
        title: const Text('Add Generic Food', style: TextStyle(color: Colors.black, fontWeight: FontWeight.w700, fontSize: 18)),
        backgroundColor: kBackground,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(CupertinoIcons.back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          decoration: BoxDecoration(
            color: kBackground,
            border: Border(top: BorderSide(color: Colors.grey.withOpacity(0.1))),
          ),
          child: SizedBox(
            height: 56,
            child: ElevatedButton(
              onPressed: _isSaving ? null : _saveProduct,
              style: ElevatedButton.styleFrom(
                backgroundColor: kPrimaryGreen,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                elevation: 0,
              ),
              child: _isSaving
                  ? const CupertinoActivityIndicator(color: Colors.white)
                  : const Text("SAVE FOOD", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1.0)),
            ),
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 20),
          children: [
            const SizedBox(height: 10),
            _buildImagePicker(),
            const SizedBox(height: 30),

            _buildSectionHeader("Basic Info"),
            _buildCard([
              _NutriTextField(label: "Food Name", controller: _nameController, isRequired: true, icon: Icons.edit_outlined, hint: "e.g. Banana, Rice"),
              const Divider(height: 24),
              _buildCategoryDropdown(),
            ]),

            const SizedBox(height: 24),

            _buildSectionHeader("Serving Info"),
            _buildCard([
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text("Is this per 100g/ml?", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
                  CupertinoSwitch(
                    value: _per100,
                    activeColor: kPrimaryGreen,
                    trackColor: Colors.grey.shade200,
                    onChanged: (v) => setState(() => _per100 = v),
                  ),
                ],
              ),
              if (!_per100) ...[
                const Divider(height: 24),
                Row(
                  children: [
                    Expanded(flex: 2, child: _NutriTextField(label: "Size", controller: _servingValueController, isNumber: true, hint: "1")),
                    const SizedBox(width: 16),
                    Expanded(flex: 1, child: _buildUnitDropdown()),
                  ],
                ),
              ] else ...[
                const Divider(height: 24),
                // Hidden field logic visual for 100g
                Row(
                  children: [
                    const Expanded(flex: 2, child: Text("Standard Amount", style: TextStyle(color: Colors.grey, fontSize: 13, fontWeight: FontWeight.w500))),
                    Expanded(flex: 1, child: _buildUnitDropdown()),
                  ],
                )
              ]
            ]),

            const SizedBox(height: 24),

            _buildSectionHeader("Macros (Required)"),
            _buildCard([
              _NutriMacroRow(label: "Calories", controller: _caloriesController, unit: "kcal", color: Colors.black),
              const Divider(height: 24),
              _NutriMacroRow(label: "Protein", controller: _proteinController, unit: "g", color: kPrimaryGreen),
              const Divider(height: 24),
              _NutriMacroRow(label: "Carbs", controller: _carbsController, unit: "g", color: Colors.blue),
              const Divider(height: 24),
              _NutriMacroRow(label: "Fat", controller: _fatController, unit: "g", color: Colors.orange),
            ]),

            const SizedBox(height: 24),

            _buildSectionHeader("Optional"),
            _buildCard([
              _NutriTextField(label: "Fiber (g)", controller: _fiberController, isNumber: true),
              const Divider(height: 24),
              _NutriTextField(label: "Sugar (g)", controller: _sugarsController, isNumber: true),
            ]),
          ],
        ),
      ),
    );
  }

  // --- WIDGET HELPERS (Copied for Consistency) ---
  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 24, bottom: 8),
      child: Text(title.toUpperCase(), style: TextStyle(color: Colors.grey.shade500, fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 0.8)),
    );
  }

  Widget _buildCard(List<Widget> children) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: kCardColor, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 15, offset: const Offset(0, 5))]),
      child: Column(children: children),
    );
  }

  Widget _buildCategoryDropdown() {
    return DropdownButtonFormField<String>(
      value: _selectedCategoryId,
      decoration: const InputDecoration(labelText: 'Category', labelStyle: TextStyle(fontSize: 13, color: Colors.grey, fontWeight: FontWeight.w500), border: InputBorder.none, contentPadding: EdgeInsets.zero, isDense: true),
      icon: const Icon(Icons.keyboard_arrow_down, color: Colors.grey),
      items: _categories.map((c) => DropdownMenuItem(value: c['id'].toString(), child: Text(c['name']))).toList(),
      onChanged: (v) => setState(() => _selectedCategoryId = v),
    );
  }

  Widget _buildUnitDropdown() {
    return DropdownButtonFormField<String>(
      value: _servingUnit,
      decoration: const InputDecoration(labelText: 'Unit', labelStyle: TextStyle(fontSize: 12, color: Colors.grey), border: InputBorder.none, contentPadding: EdgeInsets.zero, isDense: true),
      items: _servingUnits.map((u) => DropdownMenuItem(value: u, child: Text(u, style: const TextStyle(fontWeight: FontWeight.bold)))).toList(),
      onChanged: (v) => setState(() => _servingUnit = v!),
    );
  }

  Widget _buildImagePicker() {
    return Center(
      child: GestureDetector(
        onTap: () => _showPremiumPicker(),
        child: Container(
          width: 110, height: 110,
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: [BoxShadow(color: kPrimaryGreen.withOpacity(0.15), blurRadius: 20, offset: const Offset(0, 8))], image: _imageFile != null ? DecorationImage(image: FileImage(_imageFile!), fit: BoxFit.cover) : null),
          child: _imageFile == null
              ? Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.add_a_photo_rounded, size: 32, color: kPrimaryGreen), const SizedBox(height: 6), Text("Add Photo", style: TextStyle(fontSize: 11, color: kPrimaryGreen, fontWeight: FontWeight.bold))])
              : null,
        ),
      ),
    );
  }

  void _showPremiumPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade200, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 24),
            const Text("Upload Food Image", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildPickerOption(Icons.camera_alt_rounded, "Camera", () { Navigator.pop(context); _pickImage(ImageSource.camera); }),
                _buildPickerOption(Icons.photo_library_rounded, "Gallery", () { Navigator.pop(context); _pickImage(ImageSource.gallery); }),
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
      child: Column(children: [Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: kPrimaryGreen.withOpacity(0.1), shape: BoxShape.circle), child: Icon(icon, color: kPrimaryGreen, size: 28)), const SizedBox(height: 8), Text(label, style: const TextStyle(fontWeight: FontWeight.w600))]),
    );
  }
}

// --- FOCUS WIDGETS ---
class _NutriTextField extends StatefulWidget {
  final String label; final TextEditingController controller; final bool isNumber; final bool isRequired; final String? hint; final IconData? icon;
  const _NutriTextField({required this.label, required this.controller, this.isNumber = false, this.isRequired = false, this.hint, this.icon});
  @override State<_NutriTextField> createState() => _NutriTextFieldState();
}
class _NutriTextFieldState extends State<_NutriTextField> {
  final FocusNode _focusNode = FocusNode(); bool _isFocused = false;
  @override void initState() { super.initState(); _focusNode.addListener(() { setState(() => _isFocused = _focusNode.hasFocus); }); }
  @override void dispose() { _focusNode.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) {
    Color iconColor = _isFocused ? const Color(0xFF00bf63) : Colors.grey.shade400;
    return Row(children: [
      if (widget.icon != null) ...[Icon(widget.icon, size: 20, color: iconColor), const SizedBox(width: 12)],
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(widget.label, style: const TextStyle(fontSize: 13, color: Colors.grey, fontWeight: FontWeight.w500)), TextFormField(focusNode: _focusNode, controller: widget.controller, keyboardType: widget.isNumber ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.black87), decoration: InputDecoration(hintText: widget.hint ?? (widget.isNumber ? "0" : "Required"), hintStyle: TextStyle(color: Colors.grey.shade300), isDense: true, contentPadding: const EdgeInsets.symmetric(vertical: 6), border: InputBorder.none), validator: widget.isRequired ? (v) => v!.isEmpty ? '' : null : null)]))
    ]);
  }
}

class _NutriMacroRow extends StatefulWidget {
  final String label; final TextEditingController controller; final String unit; final Color color;
  const _NutriMacroRow({required this.label, required this.controller, required this.unit, required this.color});
  @override State<_NutriMacroRow> createState() => _NutriMacroRowState();
}
class _NutriMacroRowState extends State<_NutriMacroRow> {
  final FocusNode _focusNode = FocusNode(); bool _isFocused = false;
  @override void initState() { super.initState(); _focusNode.addListener(() { setState(() => _isFocused = _focusNode.hasFocus); }); }
  @override void dispose() { _focusNode.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) {
    return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Row(children: [Container(width: 8, height: 8, decoration: BoxDecoration(color: widget.color, shape: BoxShape.circle)), const SizedBox(width: 12), Text(widget.label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.black))]),
      Row(children: [SizedBox(width: 60, child: TextFormField(focusNode: _focusNode, controller: widget.controller, textAlign: TextAlign.end, keyboardType: const TextInputType.numberWithOptions(decimal: true), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _isFocused ? const Color(0xFF00bf63) : Colors.black), decoration: InputDecoration(hintText: "0", hintStyle: TextStyle(color: Colors.grey.shade300), border: InputBorder.none, isDense: true))), const SizedBox(width: 4), Text(widget.unit, style: TextStyle(color: _isFocused ? const Color(0xFF00bf63) : Colors.grey.shade500, fontSize: 14))])
    ]);
  }
}