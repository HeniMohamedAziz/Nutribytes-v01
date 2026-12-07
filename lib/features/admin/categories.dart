import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:nutribytev01/supabase/supabase_init.dart';

class CategoriesManagementScreen extends StatefulWidget {
  const CategoriesManagementScreen({super.key});
  @override
  State<CategoriesManagementScreen> createState() => _CategoriesManagementScreenState();
}

class _CategoriesManagementScreenState extends State<CategoriesManagementScreen> {
  final _supabase = SupabaseManager().client;
  List<Map<String, dynamic>> _categories = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    setState(() => _isLoading = true);
    try {
      final data = await _supabase.from('categories').select().order('name');
      setState(() { _categories = List<Map<String, dynamic>>.from(data); _isLoading = false; });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _deleteCat(String id) async {
    await _supabase.from('categories').delete().eq('id', id);
    _loadCategories();
  }

  void _showAddSheet() {
    final nameC = TextEditingController();
    final iconC = TextEditingController(text: 'bolt');
    final colorC = TextEditingController(text: '#00bf63');

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Container(
          padding: const EdgeInsets.all(32),
          decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("New Category", style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Color(0xFF151517), letterSpacing: -0.5)),
              const SizedBox(height: 24),
              _buildInput("Name", nameC),
              _buildInput("Material Icon Name", iconC),
              _buildInput("Hex Color", colorC),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity, height: 56,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00bf63), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)), elevation: 0),
                  onPressed: () async {
                    await _supabase.from('categories').insert({'name': nameC.text, 'icon': iconC.text, 'color': colorC.text});
                    Navigator.pop(context);
                    _loadCategories();
                  },
                  child: const Text("Save Category", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInput(String label, TextEditingController controller) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          filled: true, fillColor: const Color(0xFFF5F5F7),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF00bf63),
        onPressed: _showAddSheet,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(context, 'Categories'),
            Expanded(
              child: _isLoading ? const Center(child: CupertinoActivityIndicator()) : ListView.builder(
                padding: const EdgeInsets.fromLTRB(24, 10, 24, 80),
                itemCount: _categories.length,
                itemBuilder: (context, index) {
                  final c = _categories[index];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: Colors.black.withOpacity(0.03), width: 1),
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 20, offset: const Offset(0, 8))],
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                      leading: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: const Color(0xFF00bf63).withOpacity(0.1), shape: BoxShape.circle),
                        child: const Icon(Icons.category_rounded, color: Color(0xFF00bf63), size: 20),
                      ),
                      title: Text(c['name'] ?? 'Unknown', style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF151517))),
                      trailing: IconButton(icon: const Icon(Icons.delete_rounded, color: Color(0xFFFF3B30)), onPressed: () => _deleteCat(c['id'])),
                    ),
                  );
                },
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
          IconButton(padding: EdgeInsets.zero, alignment: Alignment.centerLeft, icon: const Icon(CupertinoIcons.back, color: Color(0xFF151517)), onPressed: () => Navigator.pop(context)),
          Text(title, style: const TextStyle(color: Color(0xFF151517), fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: -0.5)),
          const SizedBox(width: 48),
        ],
      ),
    );
  }
}