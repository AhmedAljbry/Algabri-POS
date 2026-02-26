import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../core/constants/app_constants.dart';
import '../../auth/providers/auth_provider.dart';
import '../../pos/providers/cart_provider.dart';
import '../providers/checkout_provider.dart';
import '../widgets/cash_payment.dart';
import '../widgets/card_payment.dart';

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen>
    with TickerProviderStateMixin {
  String? _selectedPaymentMethod;

  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOut,
    );
    _fadeController.forward();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  void _completeOrder({
    required String paymentMethod,
    double? amountReceived,
  }) async {
    final cashierName =
        ref.read(authProvider.notifier).currentCashierName;

    await ref.read(checkoutProvider.notifier).processOrder(
          paymentMethod: paymentMethod,
          cashierName: cashierName,
          amountReceived: amountReceived,
        );

    if (!mounted) return;

    final state = ref.read(checkoutProvider);
    if (state.status == CheckoutStatus.success) {
      context.go('/checkout/success');
    } else if (state.status == CheckoutStatus.error) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(state.errorMessage ?? 'Checkout failed'),
          backgroundColor: NexusTheme.errorRed,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cartItems = ref.watch(cartProvider);
    final subtotal =
        cartItems.fold(0.0, (sum, item) => sum + item.subtotal);
    final taxAmount =
        double.parse((subtotal * VAT_RATE).toStringAsFixed(2));
    final total =
        double.parse((subtotal + taxAmount).toStringAsFixed(2));

    return Scaffold(
      backgroundColor: NexusTheme.backgroundOffWhite,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: NexusTheme.surfaceWhite,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: NexusTheme.textSecondary.withValues(alpha: 0.1),
              ),
            ),
            child: const Icon(
              Icons.arrow_back_rounded,
              size: 20,
              color: NexusTheme.textPrimary,
            ),
          ),
          onPressed: () => context.pop(),
        ),
        title: const Text(
          'Checkout',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: NexusTheme.textPrimary,
            letterSpacing: -0.3,
          ),
        ),
      ),
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Left — Order Summary (55%)
              Expanded(
                flex: 55,
                child: _buildOrderSummary(
                  cartItems, subtotal, taxAmount, total,
                ),
              ),
              const SizedBox(width: 24),

              // Right — Payment Method (45%)
              Expanded(
                flex: 45,
                child: _buildPaymentSection(total),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOrderSummary(
    List cartItems,
    double subtotal,
    double taxAmount,
    double total,
  ) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: NexusTheme.surfaceWhite.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.6),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Order Summary',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: NexusTheme.textPrimary,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 20),

              // Items list
              Expanded(
                child: ListView.separated(
                  itemCount: cartItems.length,
                  separatorBuilder: (_, __) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Container(
                      height: 1,
                      color: NexusTheme.textSecondary.withValues(alpha: 0.06),
                    ),
                  ),
                  itemBuilder: (context, index) {
                    final item = cartItems[index];
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.product.name,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: NexusTheme.textPrimary,
                              ),
                            ),
                          ),
                          Text(
                            'x${item.quantity}',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: NexusTheme.textSecondary
                                  .withValues(alpha: 0.6),
                            ),
                          ),
                          const SizedBox(width: 20),
                          SizedBox(
                            width: 70,
                            child: Text(
                              item.subtotal.toStringAsFixed(2),
                              textAlign: TextAlign.right,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: NexusTheme.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),

              // Totals
              Container(
                height: 1,
                color: NexusTheme.textSecondary.withValues(alpha: 0.08),
              ),
              const SizedBox(height: 14),
              _buildTotalRow('Subtotal', '${subtotal.toStringAsFixed(2)} SAR',
                  isSubtle: true),
              const SizedBox(height: 6),
              _buildTotalRow(
                  'VAT (15%)', '${taxAmount.toStringAsFixed(2)} SAR',
                  isSubtle: true),
              const SizedBox(height: 10),
              Container(
                height: 2,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      NexusTheme.primaryBlue.withValues(alpha: 0.0),
                      NexusTheme.primaryBlue.withValues(alpha: 0.15),
                      NexusTheme.primaryBlue.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'TOTAL',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: NexusTheme.textPrimary,
                      letterSpacing: 0.5,
                    ),
                  ),
                  Text(
                    '${total.toStringAsFixed(2)} SAR',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: NexusTheme.primaryBlue,
                      letterSpacing: -0.5,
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

  Widget _buildPaymentSection(double total) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Payment Method',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: NexusTheme.textPrimary,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 20),

        // Payment method buttons
        Row(
          children: [
            Expanded(
              child: _PaymentMethodCard(
                icon: Icons.payments_rounded,
                label: 'Cash',
                isSelected: _selectedPaymentMethod == 'cash',
                onTap: () => setState(() => _selectedPaymentMethod = 'cash'),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: _PaymentMethodCard(
                icon: Icons.credit_card_rounded,
                label: 'Card',
                isSelected: _selectedPaymentMethod == 'card',
                onTap: () => setState(() => _selectedPaymentMethod = 'card'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),

        // Payment details
        if (_selectedPaymentMethod == 'cash')
          Expanded(
            child: CashPayment(
              totalAmount: total,
              onConfirm: (amountReceived) => _completeOrder(
                paymentMethod: 'cash',
                amountReceived: amountReceived,
              ),
            ),
          ),
        if (_selectedPaymentMethod == 'card')
          Expanded(
            child: CardPayment(
              onComplete: () => _completeOrder(
                paymentMethod: 'card_simulated',
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildTotalRow(String label, String value, {bool isSubtle = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: isSubtle
                ? NexusTheme.textSecondary.withValues(alpha: 0.6)
                : NexusTheme.textPrimary,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: isSubtle ? FontWeight.w500 : FontWeight.w700,
            color: isSubtle
                ? NexusTheme.textSecondary.withValues(alpha: 0.7)
                : NexusTheme.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _PaymentMethodCard extends StatefulWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _PaymentMethodCard({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  State<_PaymentMethodCard> createState() => _PaymentMethodCardState();
}

class _PaymentMethodCardState extends State<_PaymentMethodCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _scaleController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _scaleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(parent: _scaleController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _scaleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _scaleController.forward(),
      onTapUp: (_) {
        _scaleController.reverse();
        widget.onTap();
      },
      onTapCancel: () => _scaleController.reverse(),
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
          height: 100,
          decoration: BoxDecoration(
            color: widget.isSelected
                ? NexusTheme.primaryBlue.withValues(alpha: 0.06)
                : NexusTheme.surfaceWhite,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: widget.isSelected
                  ? NexusTheme.primaryBlue.withValues(alpha: 0.3)
                  : NexusTheme.textSecondary.withValues(alpha: 0.1),
              width: widget.isSelected ? 2 : 1,
            ),
            boxShadow: widget.isSelected
                ? [
                    BoxShadow(
                      color: NexusTheme.primaryBlue.withValues(alpha: 0.1),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                widget.icon,
                size: 32,
                color: widget.isSelected
                    ? NexusTheme.primaryBlue
                    : NexusTheme.textSecondary.withValues(alpha: 0.5),
              ),
              const SizedBox(height: 8),
              Text(
                widget.label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: widget.isSelected
                      ? NexusTheme.primaryBlue
                      : NexusTheme.textSecondary,
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
