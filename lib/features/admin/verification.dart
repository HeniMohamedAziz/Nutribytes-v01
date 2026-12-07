import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:nutribytev01/supabase/supabase_init.dart';
import 'package:nutribytev01/features/product/product.dart';

class ProductVerificationScreen extends StatefulWidget {
  const ProductVerificationScreen({super.key});
  @override
  State<ProductVerificationScreen> createState() => _ProductVerificationScreenState();
}

class _ProductVerificationScreenState extends State<ProductVerificationScreen> {
  final _supabase = SupabaseManager().client;
  List<Map<String, dynamic>> _unverifiedProducts = [];
  bool _isLoading = true;

  // Color palette
  static const _dark = Color(0xFF151517);
  static const _green = Color(0xFF00bf63);
  static const _red = Color(0xFFFF3B30);

  @override
  void initState() {
    super.initState();
    _loadUnverifiedProducts();
  }

  Future<void> _loadUnverifiedProducts() async {
    setState(() => _isLoading = true);
    try {
      final products = await _supabase
          .from('products')
          .select('*, profiles:created_by(username)')
          .eq('is_verified', false)
          .order('created_at', ascending: false);

      if (mounted) {
        setState(() {
          _unverifiedProducts = List<Map<String, dynamic>>.from(products);
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _verifyProduct(String productId) async {
    try {
      // UPDATED: Now it verifies AND removes the 'community' tag
      await _supabase.from('products').update({
        'is_verified': true,
        'source': 'nutribytes'
      }).eq('id', productId);

      _showToast("Product verified successfully!", isError: false);
      _loadUnverifiedProducts();
    } catch (e) {
      debugPrint("Verification error: $e");
      _showToast("Error verifying product.", isError: true);
    }
  }

  Future<void> _deleteProduct(String productId) async {
    final confirm = await showCupertinoDialog<bool>(
      context: context,
      builder: (BuildContext context) => CupertinoAlertDialog(
        title: const Text("Delete Product"),
        content: const Text("Are you sure you want to reject and delete this product? All related data (nutrition, scans, favorites) will be permanently erased."),
        actions: [
          CupertinoDialogAction(
            child: const Text("Cancel", style: TextStyle(color: Color(0xFF007AFF))),
            onPressed: () => Navigator.pop(context, false),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Delete"),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isLoading = true);

    try {
      // CLEANED UP: Because you added ON DELETE CASCADE to your database,
      // this ONE line now deletes the product AND all related nutrition facts, scans, etc!
      await _supabase.from('products').delete().eq('id', productId);

      _showToast("Product and all associated data deleted.", isError: false);
      _loadUnverifiedProducts();
    } catch (e) {
      debugPrint("Deletion error: $e"); // Prints exact error to your console
      _showToast("Error deleting product.", isError: true);
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showToast(String msg, {required bool isError}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(fontWeight: FontWeight.w600)),
        backgroundColor: isError ? _red : _green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(20),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(context, 'Verify Products'),
            Expanded(
              child: _isLoading
                  ? const Center(child: CupertinoActivityIndicator())
                  : _unverifiedProducts.isEmpty
                  ? _buildEmptyState()
                  : ListView.builder(
                padding: const EdgeInsets.fromLTRB(24, 10, 24, 40),
                physics: const BouncingScrollPhysics(),
                itemCount: _unverifiedProducts.length,
                itemBuilder: (context, index) {
                  final product = _unverifiedProducts[index];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: Colors.black.withOpacity(0.03), width: 1),
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 20, offset: const Offset(0, 8))],
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(16),
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: product['image_url'] != null
                            ? Image.network(product['image_url'], width: 50, height: 50, fit: BoxFit.cover)
                            : Container(width: 50, height: 50, color: Colors.grey.shade100, child: const Icon(Icons.fastfood, color: Colors.grey)),
                      ),
                      title: Text(product['name'] ?? 'Unknown', style: const TextStyle(fontWeight: FontWeight.w800, color: _dark), maxLines: 1, overflow: TextOverflow.ellipsis),
                      subtitle: Text("By: ${product['profiles']?['username'] ?? 'Unknown'}", style: TextStyle(color: Colors.grey.shade500, fontWeight: FontWeight.w500)),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                              icon: const Icon(Icons.check_circle_rounded, color: _green, size: 28),
                              onPressed: () => _verifyProduct(product['id'])
                          ),
                          IconButton(
                              icon: const Icon(Icons.cancel_rounded, color: _red, size: 28),
                              onPressed: () => _deleteProduct(product['id'])
                          ),
                        ],
                      ),
                      onTap: () => ProductDetailModal.show(context, product['id']),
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

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(color: _green.withOpacity(0.1), shape: BoxShape.circle),
            child: const Icon(Icons.verified_rounded, color: _green, size: 48),
          ),
          const SizedBox(height: 24),
          const Text("All Caught Up!", style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: _dark)),
          const SizedBox(height: 8),
          Text("No products are pending verification.", style: TextStyle(color: Colors.grey.shade500, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _buildAppBar(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 10, 24, 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(padding: EdgeInsets.zero, alignment: Alignment.centerLeft, icon: const Icon(CupertinoIcons.back, color: _dark), onPressed: () => Navigator.pop(context)),
          Text(title, style: const TextStyle(color: _dark, fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: -0.5)),
          const SizedBox(width: 48),
        ],
      ),
    );
  }
}