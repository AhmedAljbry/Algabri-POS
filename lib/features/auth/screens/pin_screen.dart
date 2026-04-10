import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../data/local/database_provider.dart';
import '../providers/auth_provider.dart';

class PinScreen extends ConsumerStatefulWidget {
  const PinScreen({super.key});

  @override
  ConsumerState<PinScreen> createState() => _PinScreenState();
}

class _PinScreenState extends ConsumerState<PinScreen>
    with TickerProviderStateMixin {
  String _pin = '';
  bool _isAuthenticating = false;
  String? _selectedCashier;
  List<String> _cashierNames = [];
  String? _errorMessage;

  late AnimationController _fadeController;
  late AnimationController _shakeController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _shakeAnimation;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOut,
    );
    _shakeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _shakeController, curve: Curves.elasticIn),
    );

    _fadeController.forward();
    _loadCashiers();
  }

  Future<void> _loadCashiers() async {
    final authRepo = ref.read(authRepositoryProvider);
    final cashiers = await authRepo.getActiveCashiers();
    if (!mounted) return;
    setState(() {
      _cashierNames = cashiers.map((c) => c.name).toList();
      if (_cashierNames.isNotEmpty) {
        _selectedCashier = _cashierNames.first;
      }
    });
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _shakeController.dispose();
    super.dispose();
  }

  void _onDigitPressed(String digit) {
    if (_pin.length >= 4 || _isAuthenticating) return;
    HapticFeedback.lightImpact();

    setState(() {
      _pin += digit;
      _errorMessage = null;
    });

    if (_pin.length == 4) {
      _authenticate();
    }
  }

  void _onBackspace() {
    if (_pin.isEmpty || _isAuthenticating) return;
    HapticFeedback.selectionClick();
    setState(() {
      _pin = _pin.substring(0, _pin.length - 1);
      _errorMessage = null;
    });
  }

  Future<void> _authenticate() async {
    if (_selectedCashier == null) return;
    setState(() => _isAuthenticating = true);

    final verified = await ref
        .read(authProvider.notifier)
        .verifyPin(_selectedCashier!, _pin);

    if (!mounted) return;

    if (verified) {
      HapticFeedback.mediumImpact();
      context.go('/pos');
    } else {
      HapticFeedback.heavyImpact();
      _shakeController.forward(from: 0);
      setState(() {
        _pin = '';
        _isAuthenticating = false;
        _errorMessage = 'Incorrect PIN';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final isShortScreen = screenHeight < 800;

    return Scaffold(
      backgroundColor: NexusTheme.backgroundOffWhite,
      body: Stack(
        children: [
          _buildBackgroundDecorations(),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildHeader(isShortScreen),
                      SizedBox(height: isShortScreen ? 24 : 40),
                      _buildPinDots(),
                      if (_errorMessage != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          _errorMessage!,
                          style: const TextStyle(
                            fontSize: 13,
                            color: NexusTheme.errorRed,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      SizedBox(height: isShortScreen ? 24 : 40),
                      _buildNumpad(isShortScreen),
                      const SizedBox(height: 28),
                      _buildSwitchUser(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBackgroundDecorations() {
    return Stack(
      children: [
        Positioned(
          top: -120,
          left: -80,
          child: Container(
            width: 350,
            height: 350,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  NexusTheme.primaryBlue.withValues(alpha: 0.06),
                  NexusTheme.primaryBlue.withValues(alpha: 0.0),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          bottom: -60,
          right: -100,
          child: Container(
            width: 280,
            height: 280,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  NexusTheme.accentGreen.withValues(alpha: 0.05),
                  NexusTheme.accentGreen.withValues(alpha: 0.0),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeader(bool isShortScreen) {
    return Column(
      children: [
        Container(
          width: isShortScreen ? 48 : 56,
          height: isShortScreen ? 48 : 56,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                NexusTheme.primaryBlue,
                NexusTheme.primaryBlue.withValues(alpha: 0.8),
              ],
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: NexusTheme.primaryBlue.withValues(alpha: 0.3),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Center(
            child: Text(
              'N',
              style: TextStyle(
                color: Colors.white,
                fontSize: isShortScreen ? 24 : 28,
                fontWeight: FontWeight.w800,
                letterSpacing: -1,
              ),
            ),
          ),
        ),
        SizedBox(height: isShortScreen ? 12 : 20),
        const Text(
          'Welcome back',
          style: TextStyle(
            fontSize: 14,
            color: NexusTheme.textSecondary,
            fontWeight: FontWeight.w400,
            letterSpacing: 0.3,
          ),
        ),
        const SizedBox(height: 4),
        // Cashier selector
        if (_cashierNames.length > 1)
          DropdownButton<String>(
            value: _selectedCashier,
            underline: const SizedBox.shrink(),
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: NexusTheme.textPrimary,
              letterSpacing: -0.3,
            ),
            items: _cashierNames.map((name) {
              return DropdownMenuItem(
                value: name,
                child: Text(name),
              );
            }).toList(),
            onChanged: (value) {
              if (value != null) {
                setState(() {
                  _selectedCashier = value;
                  _pin = '';
                  _errorMessage = null;
                });
              }
            },
          )
        else
          Text(
            _selectedCashier ?? '',
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: NexusTheme.textPrimary,
              letterSpacing: -0.3,
            ),
          ),
      ],
    );
  }

  Widget _buildPinDots() {
    return AnimatedBuilder(
      animation: _shakeAnimation,
      builder: (context, child) {
        final shake = _shakeAnimation.value * 12;
        return Transform.translate(
          offset: Offset(
            shake *
                ((_shakeAnimation.value * 10).toInt().isEven ? 1 : -1),
            0,
          ),
          child: child,
        );
      },
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(4, (index) {
          final isFilled = index < _pin.length;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            margin: const EdgeInsets.symmetric(horizontal: 10),
            width: isFilled ? 18 : 16,
            height: isFilled ? 18 : 16,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isFilled
                  ? NexusTheme.primaryBlue
                  : Colors.transparent,
              border: Border.all(
                color: isFilled
                    ? NexusTheme.primaryBlue
                    : NexusTheme.textSecondary.withValues(alpha: 0.3),
                width: 2,
              ),
              boxShadow: isFilled
                  ? [
                      BoxShadow(
                        color: NexusTheme.primaryBlue
                            .withValues(alpha: 0.3),
                        blurRadius: 8,
                        spreadRadius: 1,
                      ),
                    ]
                  : null,
            ),
          );
        }),
      ),
    );
  }

  Widget _buildNumpad(bool isShortScreen) {
    return Container(
      decoration: BoxDecoration(
        color: NexusTheme.surfaceWhite.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.5),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
          child: Padding(
            padding: EdgeInsets.all(isShortScreen ? 12 : 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildNumRow(['1', '2', '3'], isShortScreen),
                SizedBox(height: isShortScreen ? 6 : 8),
                _buildNumRow(['4', '5', '6'], isShortScreen),
                SizedBox(height: isShortScreen ? 6 : 8),
                _buildNumRow(['7', '8', '9'], isShortScreen),
                SizedBox(height: isShortScreen ? 6 : 8),
                _buildNumRow(['', '0', 'back'], isShortScreen),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNumRow(List<String> keys, bool isShortScreen) {
    final keyWidth = isShortScreen ? 64.0 : 76.0;
    final keyHeight = isShortScreen ? 56.0 : 64.0;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: keys.map((key) {
        if (key.isEmpty) {
          return SizedBox(width: keyWidth, height: keyHeight);
        }
        if (key == 'back') {
          return _buildKeyButton(
            child: Icon(
              Icons.backspace_outlined,
              size: isShortScreen ? 20 : 22,
              color: NexusTheme.textSecondary.withValues(alpha: 0.7),
            ),
            onTap: _onBackspace,
            isShortScreen: isShortScreen,
          );
        }
        return _buildKeyButton(
          child: Text(
            key,
            style: TextStyle(
              fontSize: isShortScreen ? 22 : 24,
              fontWeight: FontWeight.w600,
              color: NexusTheme.textPrimary,
            ),
          ),
          onTap: () => _onDigitPressed(key),
          isShortScreen: isShortScreen,
        );
      }).toList(),
    );
  }

  Widget _buildKeyButton({
    required Widget child,
    required VoidCallback onTap,
    required bool isShortScreen,
  }) {
    final keyWidth = isShortScreen ? 64.0 : 76.0;
    final keyHeight = isShortScreen ? 56.0 : 64.0;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: _ScaleTapButton(
        onTap: onTap,
        child: Container(
          width: keyWidth,
          height: keyHeight,
          decoration: BoxDecoration(
            color:
                NexusTheme.backgroundOffWhite.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color:
                  NexusTheme.textSecondary.withValues(alpha: 0.08),
            ),
          ),
          child: Center(child: child),
        ),
      ),
    );
  }

  Widget _buildSwitchUser() {
    return TextButton.icon(
      onPressed: () => context.go('/login'),
      icon: Icon(
        Icons.swap_horiz_rounded,
        size: 18,
        color: NexusTheme.textSecondary.withValues(alpha: 0.6),
      ),
      label: Text(
        'Switch User',
        style: TextStyle(
          fontSize: 13,
          color: NexusTheme.textSecondary.withValues(alpha: 0.6),
          fontWeight: FontWeight.w500,
        ),
      ),
      style: TextButton.styleFrom(
        padding:
            const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }
}

/// A reusable button that scales down on press and back up on release.
class _ScaleTapButton extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;

  const _ScaleTapButton({required this.child, required this.onTap});

  @override
  State<_ScaleTapButton> createState() => _ScaleTapButtonState();
}

class _ScaleTapButtonState extends State<_ScaleTapButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );
    _scale = Tween<double>(begin: 1.0, end: 0.9).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _controller.forward(),
      onTapUp: (_) {
        _controller.reverse();
        widget.onTap();
      },
      onTapCancel: () => _controller.reverse(),
      child: ScaleTransition(scale: _scale, child: widget.child),
    );
  }
}
