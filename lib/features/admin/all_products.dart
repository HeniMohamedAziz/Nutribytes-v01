import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:nutribytev01/supabase/supabase_init.dart';
import 'package:nutribytev01/features/product/edit_product.dart';

class AllProductsScreen extends StatefulWidget {
  const AllProductsScreen({super.key});
  @override
  State<AllProductsScreen> createState() => _AllProductsScreenState();
}

class _AllProductsScreenState extends State<AllProductsScreen> {
  final _supabase = SupabaseManager().client;
  List<Map<String, dynamic>> _products = [];
  List<Map<String, dynamic>> _filtered = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    setState(() => _isLoading = true);
    try {
      final data = await _supabase.from('products').select().order('created_at', ascending: false);
      setState(() { _products = List<Map<String, dynamic>>.from(data); _filtered = _products; _isLoading = false; });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  void _filter(String q) {
    setState(() {
      _filtered = _products.where((p) => (p['name'] ?? '').toString().toLowerCase().contains(q.toLowerCase())).toList();
    });
  }

  Future<void> _delete(String id) async {
    await _supabase.from('products').delete().eq('id', id);
    _loadProducts();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(context, 'Database'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
              child: CupertinoSearchTextField(
                onChanged: _filter,
                placeholder: 'Search products...',
                padding: const EdgeInsets.all(14),
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            Expanded(
              child: _isLoading ? const Center(child: CupertinoActivityIndicator()) : ListView.builder(
                padding: const EdgeInsets.fromLTRB(24, 10, 24, 40),
                itemCount: _filtered.length,
                itemBuilder: (context, index) {
                  final p = _filtered[index];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: Colors.black.withOpacity(0.03), width: 1),
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 20, offset: const Offset(0, 8))],
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(12),
                      leading: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: p['image_url'] != null ? Image.network(p['image_url'], width: 50, height: 50, fit: BoxFit.cover) : Container(width: 50, height: 50, color: Colors.grey.shade100, child: const Icon(Icons.fastfood, color: Colors.grey))
                      ),
                      title: Text(p['name'] ?? 'Unknown', style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF151517)), maxLines: 1, overflow: TextOverflow.ellipsis),
                      subtitle: Text(p['product_type']?.toUpperCase() ?? 'BRANDED', style: TextStyle(fontSize: 10, color: Colors.grey.shade500, fontWeight: FontWeight.w800, letterSpacing: 1)),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(icon: const Icon(Icons.edit_rounded, color: Color(0xFF007AFF)), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => EditProductScreen(productId: p['id']))).then((_) => _loadProducts())),
                          IconButton(icon: const Icon(Icons.delete_rounded, color: Color(0xFFFF3B30)), onPressed: () => _delete(p['id'])),
                        ],
                      ),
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