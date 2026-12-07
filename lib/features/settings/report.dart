import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:nutribytev01/supabase/supabase_init.dart';

class ReportScreen extends StatefulWidget {
  final String productId;

  const ReportScreen({super.key, required this.productId});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  final _supabase = SupabaseManager().client;
  final _formKey = GlobalKey<FormState>();

  String _reason = 'Incorrect information';
  final _descriptionController = TextEditingController();
  bool _isLoading = false;

  // --- THEME CONSTANTS (Matched to AddProductScreen) ---
  static const Color kPrimaryGreen = Color(0xFF00bf63);
  static const Color kBackground = Color(0xFFFAFAFA);
  static const Color kCardColor = Colors.white;

  final List<String> _reasons = [
    'Incorrect information',
    'Wrong nutrition values',
    'Duplicate product',
    'Inappropriate image',
    'Other',
  ];

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return;

    setState(() => _isLoading = true);

    try {
      await _supabase.from('product_reports').insert({
        'user_id': userId,
        'product_id': widget.productId,
        'reason': _reason,
        'description': _descriptionController.text.trim(),
        'status': 'pending',
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Report submitted successfully!'),
            backgroundColor: kPrimaryGreen,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackground,
      appBar: AppBar(
        title: const Text(
            'Report Product',
            style: TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.w700,
                fontSize: 18
            )
        ),
        backgroundColor: kBackground,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(CupertinoIcons.back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Form(
        key: _formKey,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(0, 20, 0, 40),
                children: [
                  // 1. HEADER
                  _buildSectionHeader("Issue Details"),

                  // 2. FORM CARD
                  _buildCard([
                    // Reason Dropdown
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 12),
                          child: Icon(Icons.flag_rounded, color: Colors.grey, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text("Reason", style: TextStyle(fontSize: 13, color: Colors.grey, fontWeight: FontWeight.w500)),
                              DropdownButtonFormField<String>(
                                value: _reason,
                                icon: const Icon(Icons.keyboard_arrow_down, color: Colors.grey),
                                decoration: const InputDecoration(
                                  border: InputBorder.none,
                                  isDense: true,
                                  contentPadding: EdgeInsets.symmetric(vertical: 8),
                                ),
                                style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.black87
                                ),
                                items: _reasons.map((r) => DropdownMenuItem(
                                  value: r,
                                  child: Text(r),
                                )).toList(),
                                onChanged: (v) => setState(() => _reason = v!),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const Divider(height: 24),

                    // Description Field
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 12),
                          child: Icon(Icons.edit_note_rounded, color: Colors.grey, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text("Description (Optional)", style: TextStyle(fontSize: 13, color: Colors.grey, fontWeight: FontWeight.w500)),
                              TextFormField(
                                controller: _descriptionController,
                                maxLines: 5,
                                maxLength: 200,
                                style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.black87
                                ),
                                decoration: InputDecoration(
                                  hintText: "Tell us more about the issue...",
                                  hintStyle: TextStyle(color: Colors.grey.shade300, fontWeight: FontWeight.normal),
                                  border: InputBorder.none,
                                  isDense: true,
                                  contentPadding: const EdgeInsets.symmetric(vertical: 8),
                                  counterText: "", // Hide generic counter to keep clean look
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ]),

                  // Helper text below card
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 10),
                    child: Text(
                      "Your report helps us maintain accurate data for the community.",
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),

            // 3. SUBMIT BUTTON AREA
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                  color: kBackground,
                  boxShadow: [
                    BoxShadow(
                        color: Colors.white.withOpacity(0.8),
                        blurRadius: 10,
                        offset: const Offset(0, -5)
                    )
                  ]
              ),
              child: SizedBox(
                height: 56,
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kPrimaryGreen,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 8,
                    shadowColor: kPrimaryGreen.withOpacity(0.4),
                  ),
                  child: _isLoading
                      ? const CupertinoActivityIndicator(color: Colors.white)
                      : const Text(
                      "SUBMIT REPORT",
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.0
                      )
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- WIDGET HELPERS (Copied & Adapted from AddProductScreen) ---

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 24, bottom: 8),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
            color: Colors.grey.shade500,
            fontSize: 12,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8
        ),
      ),
    );
  }

  Widget _buildCard(List<Widget> children) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: kCardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 15,
              offset: const Offset(0, 5)
          )
        ],
      ),
      child: Column(children: children),
    );
  }
}