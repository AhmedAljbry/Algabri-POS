import 'package:flutter/material.dart';

import '../../app/theme.dart';

class SyncIndicator extends StatefulWidget {
  final String status; // 'synced', 'syncing', 'pending', 'offline', 'error'
  final int pendingCount;

  const SyncIndicator({
    super.key,
    this.status = 'synced',
    this.pendingCount = 0,
  });

  @override
  State<SyncIndicator> createState() => _SyncIndicatorState();
}

class _SyncIndicatorState extends State<SyncIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: _pulseDuration,
    );
    _pulseAnimation = Tween<double>(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    if (_shouldPulse) {
      _pulseController.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant SyncIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_shouldPulse && !_pulseController.isAnimating) {
      _pulseController.duration = _pulseDuration;
      _pulseController.repeat(reverse: true);
    } else if (!_shouldPulse) {
      _pulseController.stop();
      _pulseController.value = 1.0;
    }
  }

  bool get _shouldPulse =>
      widget.status == 'synced' || widget.status == 'syncing';

  Duration get _pulseDuration => widget.status == 'syncing'
      ? const Duration(milliseconds: 800)
      : const Duration(milliseconds: 1500);

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Color get _dotColor {
    switch (widget.status) {
      case 'synced':
        return NexusTheme.accentGreen;
      case 'syncing':
        return NexusTheme.primaryBlue;
      case 'pending':
        return NexusTheme.warningAmber;
      case 'offline':
        return Colors.grey;
      case 'error':
        return NexusTheme.errorRed;
      default:
        return NexusTheme.accentGreen;
    }
  }

  String get _label {
    switch (widget.status) {
      case 'synced':
        return 'Synced';
      case 'syncing':
        return 'Syncing...';
      case 'pending':
        return '${widget.pendingCount} Pending';
      case 'offline':
        return 'Offline';
      case 'error':
        return 'Error';
      default:
        return 'Synced';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: _dotColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _dotColor.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: _pulseAnimation,
            builder: (context, child) {
              return Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _dotColor.withValues(alpha: _pulseAnimation.value),
                  boxShadow: [
                    BoxShadow(
                      color: _dotColor.withValues(alpha: 0.4),
                      blurRadius: 6,
                      spreadRadius: 1,
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(width: 6),
          Text(
            _label,
            style: TextStyle(
              color: _dotColor,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}
