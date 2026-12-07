import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:nutribytev01/supabase/supabase_init.dart';

class AppInsightsScreen extends StatefulWidget {
  const AppInsightsScreen({super.key});
  @override
  State<AppInsightsScreen> createState() => _AppInsightsScreenState();
}

class _AppInsightsScreenState extends State<AppInsightsScreen> {
  final _supabase = SupabaseManager().client;
  List<Map<String, dynamic>> _insights = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadInsights();
  }

  Future<void> _loadInsights() async {
    setState(() => _isLoading = true);
    try {
      final data = await _supabase.from('app_insights').select().order('created_at', ascending: false);
      setState(() { _insights = List<Map<String, dynamic>>.from(data); _isLoading = false; });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _delete(String id) async {
    await _supabase.from('app_insights').delete().eq('id', id);
    _loadInsights();
  }

  void _showAddSheet() {
    final textC = TextEditingController();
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
              const Text("New Insight Fact", style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Color(0xFF151517), letterSpacing: -0.5)),
              const SizedBox(height: 24),
              TextField(
                controller: textC, maxLines: 4,
                decoration: InputDecoration(
                  hintText: "Did you know...",
                  filled: true, fillColor: const Color(0xFFF5F5F7),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity, height: 56,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00C7BE), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)), elevation: 0),
                  onPressed: () async {
                    await _supabase.from('app_insights').insert({'content': textC.text});
                    Navigator.pop(context);
                    _loadInsights();
                  },
                  child: const Text("Save Fact", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF00C7BE),
        onPressed: _showAddSheet,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(context, 'App Insights'),
            Expanded(
              child: _isLoading ? const Center(child: CupertinoActivityIndicator()) : ListView.builder(
                padding: const EdgeInsets.fromLTRB(24, 10, 24, 80),
                itemCount: _insights.length,
                itemBuilder: (context, index) {
                  final item = _insights[index];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: Colors.black.withOpacity(0.03), width: 1),
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 20, offset: const Offset(0, 8))],
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(color: const Color(0xFF00C7BE).withOpacity(0.1), shape: BoxShape.circle),
                          child: const Icon(Icons.lightbulb_rounded, color: Color(0xFF00C7BE), size: 20),
                        ),
                        const SizedBox(width: 16),
                        Expanded(child: Text(item['content'] ?? '', style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF151517), height: 1.5))),
                        IconButton(icon: const Icon(Icons.delete_rounded, color: Color(0xFFFF3B30)), onPressed: () => _delete(item['id'])),
                      ],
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