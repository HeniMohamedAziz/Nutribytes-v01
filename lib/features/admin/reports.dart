import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:nutribytev01/supabase/supabase_init.dart';

class ProductReportsScreen extends StatefulWidget {
  const ProductReportsScreen({super.key});
  @override
  State<ProductReportsScreen> createState() => _ProductReportsScreenState();
}

class _ProductReportsScreenState extends State<ProductReportsScreen> {
  final _supabase = SupabaseManager().client;
  List<Map<String, dynamic>> _reports = [];
  bool _isLoading = true;

  // Color palette
  static const _bg = Color(0xFFF5F5F7);
  static const _surface = Colors.white;
  static const _dark = Color(0xFF151517);
  static const _green = Color(0xFF00bf63);
  static const _blue = Color(0xFF007AFF);
  static const _red = Color(0xFFFF3B30);

  @override
  void initState() {
    super.initState();
    _loadReports();
  }

  Future<void> _loadReports() async {
    setState(() => _isLoading = true);
    try {
      final reports = await _supabase
          .from('product_reports')
          .select('*, products(name, image_url), profiles:user_id(username)')
          .eq('status', 'pending')
          .order('created_at', ascending: false);

      if (mounted) {
        setState(() {
          _reports = List<Map<String, dynamic>>.from(reports);
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _resolveReport(String reportId, String status, String adminNotes) async {
    setState(() => _isLoading = true);
    try {
      await _supabase.from('product_reports').update({
        'status': status,
        'resolved_by': _supabase.auth.currentUser!.id,
        'resolved_at': DateTime.now().toIso8601String(),
        'admin_notes': adminNotes.isEmpty ? null : adminNotes,
      }).eq('id', reportId);

      _showToast(status == 'resolved' ? "Report resolved." : "Report dismissed.");
      _loadReports();
    } catch (e) {
      _showToast("Error updating report.");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showToast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(fontWeight: FontWeight.w600)),
        backgroundColor: _dark,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  String _formatDate(String? dateStr) {
    if (dateStr == null) return 'Unknown';
    try {
      final date = DateTime.parse(dateStr);
      final List<String> months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
      ];
      return "${months[date.month - 1]} ${date.day}, ${date.year}";
    } catch (e) {
      return 'Invalid Date';
    }
  }

  // --- BOTTOM SHEET DETAILS ---
  void _showReportDetails(Map<String, dynamic> report) {
    final product = report['products'] ?? {};
    final reporter = report['profiles']?['username'] ?? 'Unknown User';
    final description = report['description'] != null && report['description'].toString().trim().isNotEmpty
        ? report['description']
        : 'No additional details provided.';

    final TextEditingController adminNotesController = TextEditingController();

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (BuildContext context) {
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
          child: Container(
            height: MediaQuery.of(context).size.height * 0.85,
            decoration: const BoxDecoration(
              color: _bg,
              borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
            ),
            child: Column(
              children: [
                // Drag Handle
                Container(
                  margin: const EdgeInsets.only(top: 12, bottom: 20),
                  height: 5,
                  width: 40,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),

                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 40),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Product Image & Title
                        Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 20, offset: const Offset(0, 10))],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(24),
                            child: product['image_url'] != null
                                ? Image.network(product['image_url'], width: 100, height: 100, fit: BoxFit.cover)
                                : Container(width: 100, height: 100, color: Colors.white, child: const Icon(Icons.fastfood, size: 40, color: Colors.grey)),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          product['name'] ?? 'Unknown Product',
                          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: _dark, letterSpacing: -0.5),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 32),

                        // Issue Details Card
                        Container(
                          decoration: BoxDecoration(
                            color: _surface,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: Colors.black.withOpacity(0.03), width: 1),
                            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 20, offset: const Offset(0, 8))],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildDetailRow(Icons.warning_amber_rounded, "Issue Reason", report['reason'] ?? 'Unknown', valueColor: _red),
                              _buildDivider(),
                              _buildDetailRow(Icons.notes_rounded, "Description", description),
                              _buildDivider(),
                              _buildDetailRow(Icons.person_outline_rounded, "Reported By", reporter),
                              _buildDivider(),
                              _buildDetailRow(Icons.calendar_today_outlined, "Date", _formatDate(report['created_at']), isLast: true),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Admin Notes Field
                        Container(
                          decoration: BoxDecoration(
                            color: _surface,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: Colors.black.withOpacity(0.03), width: 1),
                            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 20, offset: const Offset(0, 8))],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(left: 20, top: 20, right: 20),
                                child: Row(
                                  children: [
                                    Icon(Icons.edit_note_rounded, color: _blue, size: 20),
                                    const SizedBox(width: 12),
                                    const Text("Admin Notes (Internal)", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _dark)),
                                  ],
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                                child: TextField(
                                  controller: adminNotesController,
                                  maxLines: 3,
                                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: _dark),
                                  decoration: InputDecoration(
                                    hintText: "Add a note about your decision...",
                                    hintStyle: TextStyle(color: Colors.grey.shade400, fontWeight: FontWeight.w400),
                                    filled: true,
                                    fillColor: _bg,
                                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                                    contentPadding: const EdgeInsets.all(16),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 32),

                        // Action Buttons
                        _buildActionButton(
                          icon: Icons.check_circle_rounded,
                          label: "Resolve Report",
                          bgColor: _green,
                          textColor: Colors.white,
                          onTap: () {
                            final notes = adminNotesController.text.trim();
                            Navigator.pop(context); // Close sheet
                            _resolveReport(report['id'], 'resolved', notes);
                          },
                        ),
                        const SizedBox(height: 12),
                        _buildActionButton(
                          icon: Icons.cancel_rounded,
                          label: "Dismiss Report",
                          bgColor: Colors.white,
                          textColor: _dark,
                          borderColor: Colors.black.withOpacity(0.05),
                          onTap: () {
                            final notes = adminNotesController.text.trim();
                            Navigator.pop(context); // Close sheet
                            _resolveReport(report['id'], 'dismissed', notes);
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value, {bool isLast = false, Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Colors.grey.shade400, size: 20),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey.shade500)),
                const SizedBox(height: 6),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: valueColor ?? _dark,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color bgColor,
    required Color textColor,
    Color? borderColor,
    required VoidCallback onTap
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(20),
          border: borderColor != null ? Border.all(color: borderColor, width: 1.5) : null,
          boxShadow: bgColor == _green
              ? [BoxShadow(color: _green.withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 8))]
              : [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: textColor, size: 22),
            const SizedBox(width: 10),
            Text(label, style: TextStyle(color: textColor, fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget _buildDivider() {
    return Divider(height: 1, indent: 56, endIndent: 20, color: Colors.grey.withOpacity(0.1));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(context, 'Reports'),

            Expanded(
              child: _isLoading
                  ? const Center(child: CupertinoActivityIndicator())
                  : _reports.isEmpty
                  ? _buildEmptyState()
                  : ListView.builder(
                padding: const EdgeInsets.fromLTRB(24, 10, 24, 40),
                physics: const BouncingScrollPhysics(),
                itemCount: _reports.length,
                itemBuilder: (context, index) {
                  final report = _reports[index];
                  final product = report['products'] ?? {};

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: Colors.black.withOpacity(0.03), width: 1),
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 20, offset: const Offset(0, 8))],
                    ),
                    child: InkWell(
                      onTap: () => _showReportDetails(report),
                      borderRadius: BorderRadius.circular(24),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: product['image_url'] != null
                              ? Image.network(product['image_url'], width: 50, height: 50, fit: BoxFit.cover)
                              : Container(width: 50, height: 50, color: Colors.grey.shade100, child: const Icon(Icons.fastfood, color: Colors.grey)),
                        ),
                        title: Text(
                            product['name'] ?? 'Unknown Product',
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: _dark, letterSpacing: -0.3),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                              report['reason'] ?? 'Issue reported',
                              style: const TextStyle(color: _red, fontSize: 13, fontWeight: FontWeight.w600),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis
                          ),
                        ),
                        trailing: Icon(CupertinoIcons.chevron_right, size: 18, color: Colors.grey.shade300),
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

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(color: _green.withOpacity(0.1), shape: BoxShape.circle),
            child: const Icon(Icons.check_circle_outline_rounded, color: _green, size: 48),
          ),
          const SizedBox(height: 24),
          const Text("All Clear!", style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: _dark)),
          const SizedBox(height: 8),
          Text("There are no pending reports.", style: TextStyle(color: Colors.grey.shade500, fontWeight: FontWeight.w500)),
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