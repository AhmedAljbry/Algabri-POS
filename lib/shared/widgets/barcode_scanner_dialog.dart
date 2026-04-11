import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../app/theme.dart';

/// Shows a full-screen dialog containing an inline [MobileScanner] widget.
///
/// Because this runs as a dialog overlay (not a new route/Activity), it stays
/// inside our landscape-locked [MainActivity] and never triggers an orientation
/// change on Android tablets.
///
/// Returns the scanned barcode string, or `null` if dismissed.
Future<String?> showBarcodeScannerDialog(BuildContext context) {
  return showDialog<String>(
    context: context,
    barrierColor: Colors.black87,
    barrierDismissible: false,
    builder: (_) => const _BarcodeScannerDialog(),
  );
}

class _BarcodeScannerDialog extends StatefulWidget {
  const _BarcodeScannerDialog();

  @override
  State<_BarcodeScannerDialog> createState() => _BarcodeScannerDialogState();
}

class _BarcodeScannerDialogState extends State<_BarcodeScannerDialog> {
  late MobileScannerController _controller;
  bool _torchOn = false;
  bool _hasReturned = false;
  DateTime? _lastScanTime;

  static const _cooldownMs = 1500;

  @override
  void initState() {
    super.initState();
    _controller = MobileScannerController(
      detectionSpeed: DetectionSpeed.normal,
      facing: CameraFacing.back,
      useNewCameraSelector: true,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_hasReturned) return;

    final barcodes = capture.barcodes;
    if (barcodes.isEmpty) return;

    final rawValue = barcodes.first.rawValue;
    if (rawValue == null || rawValue.isEmpty) return;

    final cleaned = rawValue.trim();
    // Only accept numeric barcodes 8–14 digits (EAN-8, EAN-13, UPC-A, ITF-14)
    if (!RegExp(r'^\d{8,14}$').hasMatch(cleaned)) return;

    // Cooldown to prevent rapid duplicates
    final now = DateTime.now();
    if (_lastScanTime != null &&
        now.difference(_lastScanTime!).inMilliseconds < _cooldownMs) {
      return;
    }
    _lastScanTime = now;
    _hasReturned = true;

    Navigator.of(context).pop(cleaned);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog.fullscreen(
      backgroundColor: Colors.black,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Camera preview — fills entire dialog
          ClipRRect(
            borderRadius: BorderRadius.circular(0),
            // Manually rotate the camera preview counter-clockwise 90 degrees
            // to counteract the landscape sensor orientation bug.
            child: RotatedBox(
              quarterTurns: 3,
              child: MobileScanner(
                controller: _controller,
                onDetect: _onDetect,
              ),
            ),
          ),

          // Scan overlay with frame
          const _ScanFrameOverlay(),

          // Top bar
          SafeArea(
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  _iconButton(
                    icon: Icons.close_rounded,
                    onTap: () => Navigator.of(context).pop(null),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Scan Barcode',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        shadows: [
                          Shadow(color: Colors.black54, blurRadius: 4),
                        ],
                      ),
                    ),
                  ),
                  _iconButton(
                    icon: _torchOn
                        ? Icons.flashlight_on_rounded
                        : Icons.flashlight_off_rounded,
                    color:
                        _torchOn ? NexusTheme.primaryBlue : Colors.black45,
                    onTap: () async {
                      await _controller.toggleTorch();
                      setState(() => _torchOn = !_torchOn);
                    },
                  ),
                ],
              ),
            ),
          ),

          // Bottom hint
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
                child: const Text(
                  'Point at a barcode',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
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

class _ScanFrameOverlay extends StatelessWidget {
  const _ScanFrameOverlay();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;

        final frameW = (w * 0.45).clamp(260.0, 420.0);
        final frameH = (h * 0.55).clamp(140.0, 220.0);

        return CustomPaint(
          size: Size(w, h),
          painter: _ScanFramePainter(frameW: frameW, frameH: frameH),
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
        center: Offset(cx, cy), width: frameW, height: frameH);

    // Dark overlay with transparent cut-out
    final overlayPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.55);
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
    const cL = 22.0;

    canvas.drawLine(Offset(rect.left, rect.top + cL),
        Offset(rect.left, rect.top), cornerPaint);
    canvas.drawLine(Offset(rect.left, rect.top),
        Offset(rect.left + cL, rect.top), cornerPaint);
    canvas.drawLine(Offset(rect.right - cL, rect.top),
        Offset(rect.right, rect.top), cornerPaint);
    canvas.drawLine(Offset(rect.right, rect.top),
        Offset(rect.right, rect.top + cL), cornerPaint);
    canvas.drawLine(Offset(rect.left, rect.bottom - cL),
        Offset(rect.left, rect.bottom), cornerPaint);
    canvas.drawLine(Offset(rect.left, rect.bottom),
        Offset(rect.left + cL, rect.bottom), cornerPaint);
    canvas.drawLine(Offset(rect.right - cL, rect.bottom),
        Offset(rect.right, rect.bottom), cornerPaint);
    canvas.drawLine(Offset(rect.right, rect.bottom),
        Offset(rect.right, rect.bottom - cL), cornerPaint);

    // Blue scan line
    final linePaint = Paint()
      ..color = NexusTheme.primaryBlue.withValues(alpha: 0.7)
      ..strokeWidth = 1.5;
    canvas.drawLine(
        Offset(rect.left + 8, cy), Offset(rect.right - 8, cy), linePaint);
  }

  @override
  bool shouldRepaint(covariant _ScanFramePainter old) =>
      old.frameW != frameW || old.frameH != frameH;
}
