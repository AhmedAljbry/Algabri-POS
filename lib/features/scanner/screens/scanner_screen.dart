import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../app/theme.dart';
import '../../../data/local/database_provider.dart';
import '../../auth/providers/auth_provider.dart';

enum ScannerMode { posAddToCart, productFormFill }

class ScannerScreen extends ConsumerStatefulWidget {
  final ScannerMode mode;

  const ScannerScreen({super.key, required this.mode});

  @override
  ConsumerState<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends ConsumerState<ScannerScreen> {
  late MobileScannerController _controller;
  bool _torchOn = false;
  bool _processing = false;
  DateTime? _lastScanTime;

  static const _cooldownMs = 1500;

  @override
  void initState() {
    super.initState();
    // Lock to landscape for the scanner screen
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    _controller = MobileScannerController(
      detectionSpeed: DetectionSpeed.normal,
      facing: CameraFacing.back,
    );
  }

  @override
  void dispose() {
    // Restore landscape-only when leaving (app is landscape-locked globally)
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onBarcodeDetected(BarcodeCapture capture) async {
    final barcodes = capture.barcodes;
    if (barcodes.isEmpty) return;

    final rawValue = barcodes.first.rawValue;
    if (rawValue == null || rawValue.isEmpty) return;

    // Only accept numeric barcodes of length 8–14
    final cleaned = rawValue.trim();
    if (!RegExp(r'^\d{8,14}$').hasMatch(cleaned)) return;

    // Cooldown to prevent rapid duplicates
    final now = DateTime.now();
    if (_lastScanTime != null &&
        now.difference(_lastScanTime!).inMilliseconds < _cooldownMs) {
      return;
    }
    if (_processing) return;

    _lastScanTime = now;
    _processing = true;

    if (widget.mode == ScannerMode.productFormFill) {
      await _controller.stop();
      if (mounted) Navigator.of(context).pop(cleaned);
      return;
    }

    // POS mode: look up product in local DB
    final productRepo = ref.read(productRepositoryProvider);
    final product = await productRepo.getByBarcode(cleaned);

    if (!mounted) {
      _processing = false;
      return;
    }

    if (product != null) {
      HapticFeedback.lightImpact();
      Navigator.of(context).pop({'action': 'add', 'product': product});
    } else {
      await _controller.stop();
      final authState = ref.read(authProvider);
      final isOwner = authState.role == 'owner' || authState.isDemo;

      if (mounted) {
        await _showNotFoundSheet(cleaned, isOwner);
      }

      if (mounted) {
        await _controller.start();
      }
    }

    _processing = false;
  }

  Future<void> _showNotFoundSheet(String barcode, bool isOwner) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: NexusTheme.warningAmber.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.search_off_rounded,
                      color: NexusTheme.warningAmber,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'Product Not Found',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: NexusTheme.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Barcode: $barcode',
                style: TextStyle(
                  fontSize: 13,
                  color: NexusTheme.textSecondary.withValues(alpha: 0.7),
                  fontFamily: 'monospace',
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  if (isOwner) ...[
                    Expanded(
                      child: SizedBox(
                        height: 46,
                        child: ElevatedButton.icon(
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text(
                            'Add New Product',
                            style: TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w700),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: NexusTheme.primaryBlue,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () {
                            Navigator.of(context).pop();
                            Navigator.of(context)
                                .pop({'action': 'create', 'barcode': barcode});
                          },
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: SizedBox(
                      height: 46,
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: NexusTheme.textSecondary,
                          side: BorderSide(
                            color:
                                NexusTheme.textSecondary.withValues(alpha: 0.2),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('Continue Scanning'),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      // No AppBar — full-screen camera fill
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Camera preview — fills entire screen
          MobileScanner(
            controller: _controller,
            onDetect: _onBarcodeDetected,
          ),

          // Darkened overlay + scan frame (drawn relative to actual render size)
          const _ScanFrameOverlay(),

          // Top control bar
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  // Close button
                  _iconButton(
                    icon: Icons.close_rounded,
                    onTap: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      widget.mode == ScannerMode.posAddToCart
                          ? 'Scan to Add to Cart'
                          : 'Scan Barcode',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        shadows: [
                          Shadow(
                            color: Colors.black54,
                            blurRadius: 4,
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Torch toggle
                  _iconButton(
                    icon: _torchOn
                        ? Icons.flashlight_on_rounded
                        : Icons.flashlight_off_rounded,
                    color: _torchOn ? NexusTheme.primaryBlue : Colors.black45,
                    onTap: () async {
                      await _controller.toggleTorch();
                      setState(() => _torchOn = !_torchOn);
                    },
                  ),
                ],
              ),
            ),
          ),

          // Bottom hint — centred horizontally, just above safe area
          Positioned(
            left: 0,
            right: 0,
            bottom: 28,
            child: Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  widget.mode == ScannerMode.posAddToCart
                      ? 'Point at a barcode — product adds automatically'
                      : 'Point at a barcode to fill the field',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _iconButton({
    required IconData icon,
    required VoidCallback onTap,
    Color color = Colors.black45,
  }) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(icon, color: Colors.white, size: 22),
        ),
      ),
    );
  }
}

// ─── Scan frame overlay ───────────────────────────────────────────────────────
//
// Uses LayoutBuilder so the frame is always centred on whatever pixel area
// the widget actually occupies — not on some pre-baked constant.
//
// Landscape metrics (typical 10" tablet):  ~1280 × 800 dp
// Frame target: roughly 55% of height tall, 45% of width wide, centred.

class _ScanFrameOverlay extends StatelessWidget {
  const _ScanFrameOverlay();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;

        // Frame dimensions scale with available space (landscape-tuned)
        final frameW = (w * 0.45).clamp(260.0, 420.0);
        final frameH = (h * 0.55).clamp(140.0, 220.0);

        return CustomPaint(
          size: Size(w, h),
          painter: _ScanFramePainter(
            frameW: frameW,
            frameH: frameH,
          ),
        );
      },
    );
  }
}

class _ScanFramePainter extends CustomPainter {
  final double frameW;
  final double frameH;

  const _ScanFramePainter({required this.frameW, required this.frameH});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;

    final rect = Rect.fromCenter(
      center: Offset(cx, cy),
      width: frameW,
      height: frameH,
    );

    // Dark overlay with transparent cut-out
    final overlayPaint = Paint()..color = Colors.black.withValues(alpha: 0.55);
    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRect(Rect.fromLTWH(0, 0, size.width, size.height)),
        Path()
          ..addRRect(
              RRect.fromRectAndRadius(rect, const Radius.circular(12))),
      ),
      overlayPaint,
    );

    // Corner guides
    final cornerPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 3.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    const cornerLen = 22.0;

    // Top-left
    canvas.drawLine(Offset(rect.left, rect.top + cornerLen),
        Offset(rect.left, rect.top), cornerPaint);
    canvas.drawLine(Offset(rect.left, rect.top),
        Offset(rect.left + cornerLen, rect.top), cornerPaint);
    // Top-right
    canvas.drawLine(Offset(rect.right - cornerLen, rect.top),
        Offset(rect.right, rect.top), cornerPaint);
    canvas.drawLine(Offset(rect.right, rect.top),
        Offset(rect.right, rect.top + cornerLen), cornerPaint);
    // Bottom-left
    canvas.drawLine(Offset(rect.left, rect.bottom - cornerLen),
        Offset(rect.left, rect.bottom), cornerPaint);
    canvas.drawLine(Offset(rect.left, rect.bottom),
        Offset(rect.left + cornerLen, rect.bottom), cornerPaint);
    // Bottom-right
    canvas.drawLine(Offset(rect.right - cornerLen, rect.bottom),
        Offset(rect.right, rect.bottom), cornerPaint);
    canvas.drawLine(Offset(rect.right, rect.bottom),
        Offset(rect.right, rect.bottom - cornerLen), cornerPaint);

    // Subtle scan-line hint at vertical centre of frame
    final linePaint = Paint()
      ..color = NexusTheme.primaryBlue.withValues(alpha: 0.7)
      ..strokeWidth = 1.5;
    canvas.drawLine(
      Offset(rect.left + 8, cy),
      Offset(rect.right - 8, cy),
      linePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ScanFramePainter old) =>
      old.frameW != frameW || old.frameH != frameH;
}
