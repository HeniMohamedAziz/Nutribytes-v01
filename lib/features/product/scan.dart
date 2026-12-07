import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:nutribytev01/supabase/supabase_init.dart';
import 'package:nutribytev01/features/product/product.dart';
import 'package:nutribytev01/features/product/add_product.dart';

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> with WidgetsBindingObserver {
  final _supabase = SupabaseManager().client;
  late MobileScannerController cameraController;

  bool _isProcessing = false;
  bool _isTorchOn = false;

  // NutriByte Green
  static const Color kPrimaryGreen = Color(0xFF00bf63);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    cameraController = MobileScannerController(
      detectionSpeed: DetectionSpeed.noDuplicates,
      returnImage: false,
      formats: [BarcodeFormat.ean13, BarcodeFormat.ean8, BarcodeFormat.upcA, BarcodeFormat.upcE],
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!cameraController.value.isInitialized) return;
    switch (state) {
      case AppLifecycleState.resumed:
        if (!_isProcessing) cameraController.start();
        break;
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        cameraController.stop();
        break;
      case AppLifecycleState.hidden:
        break;
    }
    super.didChangeAppLifecycleState(state);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    cameraController.dispose();
    super.dispose();
  }

  Future<void> _handleBarcode(BarcodeCapture capture) async {
    if (_isProcessing) return;
    if (capture.barcodes.isEmpty) return;

    final barcode = capture.barcodes.first.rawValue;
    if (barcode == null) return;

    setState(() => _isProcessing = true);

    try {
      final response = await _supabase
          .from('products')
          .select('id')
          .eq('barcode', barcode)
          .maybeSingle();

      if (!mounted) return;

      if (response != null) {
        // --- PRODUCT FOUND ---
        final productId = response['id'];
        final userId = _supabase.auth.currentUser?.id;
        if (userId != null) {
          _supabase.from('scan_history').insert({
            'user_id': userId,
            'product_id': productId,
          }).catchError((_) {});
        }

        await showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (context) => ProductDetailSheet(productId: productId),
        );

        if (mounted) {
          setState(() => _isProcessing = false);
        }

      } else {
        // --- PRODUCT NOT FOUND (Pop-up) ---
        await cameraController.stop();
        await _showNotFoundDialog(barcode);
      }
    } catch (e) {
      debugPrint("Scan Error: $e");
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  // ✅ UPDATED: Premium, Compact, Persuasive Dialog
  Future<void> _showNotFoundDialog(String barcode) async {
    final nav = Navigator.of(context);

    await showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => _PremiumNotFoundDialog(
        barcode: barcode,
        onAddProduct: () {
          Navigator.pop(context);
          nav.pushReplacement(
            MaterialPageRoute(builder: (_) => AddProductScreen(barcode: barcode)),
          );
        },
        onCancel: () {
          Navigator.pop(context);
        },
      ),
    );

    // Resume scanning
    if (mounted) {
      setState(() => _isProcessing = false);
      cameraController.start();
    }
  }

  @override
  Widget build(BuildContext context) {
    final double scanWindowWidth = MediaQuery.of(context).size.width * 0.85;
    final double scanWindowHeight = 220;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // A. CAMERA LAYER
          MobileScanner(
            controller: cameraController,
            onDetect: _handleBarcode,
          ),

          // B. DARK OVERLAY
          CustomPaint(
            painter: ScannerOverlayPainter(
              scanWindow: Rect.fromCenter(
                center: Offset(MediaQuery.of(context).size.width / 2, MediaQuery.of(context).size.height / 2),
                width: scanWindowWidth,
                height: scanWindowHeight,
              ),
            ),
            child: Container(),
          ),

          // C. GREEN BORDER FRAME
          Center(
            child: Container(
              width: scanWindowWidth,
              height: scanWindowHeight,
              decoration: BoxDecoration(
                border: Border.all(color: kPrimaryGreen, width: 3),
                borderRadius: BorderRadius.circular(20),
              ),
              child: _isProcessing
                  ? const Center(child: CupertinoActivityIndicator(color: Colors.white, radius: 20))
                  : null,
            ),
          ),

          // D. UI CONTROLS
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildCircleBtn(Icons.close, () => Navigator.pop(context)),
                      const Text(
                          "Scan Product",
                          style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600, letterSpacing: 0.5)
                      ),
                      _buildCircleBtn(_isTorchOn ? Icons.flash_on : Icons.flash_off, () {
                        cameraController.toggleTorch();
                        setState(() => _isTorchOn = !_isTorchOn);
                      }),
                    ],
                  ),
                ),
                const Spacer(),
                const SizedBox(height: 250),
                const Text(
                  "Place barcode inside the frame",
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.5,
                  ),
                ),
                const Spacer(),
                const SizedBox(height: 30),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCircleBtn(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.4),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: Colors.white, size: 24),
      ),
    );
  }
}

// NEW: Compact, Premium & Convincing Pop-up

class _PremiumNotFoundDialog extends StatelessWidget {
  final String barcode;
  final VoidCallback onAddProduct;
  final VoidCallback onCancel;

  static const Color kPrimaryGreen = Color(0xFF00bf63);

  const _PremiumNotFoundDialog({
    required this.barcode,
    required this.onAddProduct,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5), // Premium blur background
      child: Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: Container(
          width: 300, // Fixed small width for "compact" look
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.15),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 1. Specific Icon Requested
              const Icon(
                Icons.search_off_rounded,
                color: kPrimaryGreen,
                size: 42,
              ),
              const SizedBox(height: 16),

              // 2. Title
              const Text(
                "Product Not Found",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Colors.black87,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 4),

              // 3. Small Grey Barcode
              Text(
                "Barcode: $barcode",
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade400,
                  fontFamily: 'monospace',
                ),
              ),

              const SizedBox(height: 20),

              // 4. The Convincing Text (HIGHLIGHTED GREEN)
              RichText(
                textAlign: TextAlign.center,
                text: TextSpan(
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade700,
                    height: 1.4,
                    fontFamily: 'SF Pro Text', // Standard iOS font or use default
                  ),
                  children: const [
                    TextSpan(text: "Be the hero! "),
                    TextSpan(
                      text: "Add this product",
                      style: TextStyle(
                        color: kPrimaryGreen,
                        fontWeight: FontWeight.w700, // Bold green
                      ),
                    ),
                    TextSpan(text: " to help the community make better choices."),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // 5. Primary Action
              SizedBox(
                width: double.infinity,
                height: 44,
                child: ElevatedButton(
                  onPressed: onAddProduct,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kPrimaryGreen,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    "Add Product",
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // 6. Cancel
              GestureDetector(
                onTap: onCancel,
                child: const Text(
                  "Cancel",
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Colors.grey,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// OVERLAY PAINTER (Unchanged)

class ScannerOverlayPainter extends CustomPainter {
  final Rect scanWindow;
  ScannerOverlayPainter({required this.scanWindow});

  @override
  void paint(Canvas canvas, Size size) {
    final backgroundPath = Path()..addRect(Rect.fromLTWH(0, 0, size.width, size.height));
    final cutoutPath = Path()..addRRect(RRect.fromRectAndRadius(scanWindow, const Radius.circular(20)));
    final path = Path.combine(PathOperation.difference, backgroundPath, cutoutPath);
    final paint = Paint()..color = Colors.black.withOpacity(0.6)..style = PaintingStyle.fill;
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}