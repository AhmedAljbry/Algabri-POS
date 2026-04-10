import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:printing/printing.dart';

import '../../../app/theme.dart';
import '../../../core/utils/pdf_generator.dart';
import '../../../data/local/database_provider.dart';
import '../providers/checkout_provider.dart';

class SuccessScreen extends ConsumerStatefulWidget {
  const SuccessScreen({super.key});

  @override
  ConsumerState<SuccessScreen> createState() => _SuccessScreenState();
}

class _SuccessScreenState extends ConsumerState<SuccessScreen>
    with TickerProviderStateMixin {
  late AnimationController _checkController;
  late AnimationController _contentController;
  late Animation<double> _checkScale;
  late Animation<double> _contentFade;
  late Animation<Offset> _contentSlide;

  @override
  void initState() {
    super.initState();
    _checkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _contentController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _checkScale = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _checkController, curve: Curves.elasticOut),
    );
    _contentFade = CurvedAnimation(
      parent: _contentController,
      curve: Curves.easeOut,
    );
    _contentSlide = Tween<Offset>(
      begin: const Offset(0, 0.15),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _contentController,
      curve: Curves.easeOutCubic,
    ));

    HapticFeedback.heavyImpact();
    _checkController.forward();
    Future.delayed(const Duration(milliseconds: 400), () {
      if (mounted) _contentController.forward();
    });
  }

  @override
  void dispose() {
    _checkController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final checkoutState = ref.watch(checkoutProvider);
    final order = checkoutState.createdOrder;

    final totalText = order != null
        ? 'Total: ${order.total.toStringAsFixed(2)} SAR'
        : 'Sale Complete';
    final invoiceText = order != null
        ? 'Invoice: ${order.invoiceNumber}'
        : '';

    return Scaffold(
      backgroundColor: NexusTheme.backgroundOffWhite,
      body: Stack(
        children: [
          // Background decoration
          Positioned(
            top: -100,
            right: -100,
            child: Container(
              width: 400,
              height: 400,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    NexusTheme.accentGreen.withValues(alpha: 0.08),
                    NexusTheme.accentGreen.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -80,
            left: -60,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    NexusTheme.primaryBlue.withValues(alpha: 0.05),
                    NexusTheme.primaryBlue.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),

          // Content
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Animated checkmark
                ScaleTransition(
                  scale: _checkScale,
                  child: Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          NexusTheme.accentGreen,
                          NexusTheme.accentGreen.withValues(alpha: 0.8),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: [
                        BoxShadow(
                          color:
                              NexusTheme.accentGreen.withValues(alpha: 0.3),
                          blurRadius: 30,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      size: 56,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 32),

                // Content with slide animation
                SlideTransition(
                  position: _contentSlide,
                  child: FadeTransition(
                    opacity: _contentFade,
                    child: Column(
                      children: [
                        const Text(
                          'Sale Complete!',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            color: NexusTheme.textPrimary,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          totalText,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: NexusTheme.primaryBlue,
                          ),
                        ),
                        if (invoiceText.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            invoiceText,
                            style: TextStyle(
                              fontSize: 14,
                              color: NexusTheme.textSecondary
                                  .withValues(alpha: 0.6),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                        const SizedBox(height: 40),

                        // Share Receipt button
                        SizedBox(
                          width: 280,
                          height: 52,
                          child: OutlinedButton.icon(
                            onPressed: order == null
                                ? null
                                : () async {
                                    try {
                                      final settingsRepo = ref.read(
                                          settingsRepositoryProvider);
                                      final storeName = await settingsRepo
                                          .getStoreName();
                                      final address = await settingsRepo
                                          .getStoreAddress();
                                      final vat = await settingsRepo
                                          .getVatNumber();
                                      final bytes =
                                          await PdfGenerator.generate(
                                        order: order,
                                        storeName: storeName,
                                        storeAddress: address,
                                        vatNumber: vat,
                                      );
                                      await Printing.sharePdf(
                                        bytes: bytes,
                                        filename:
                                            '${order.invoiceNumber}.pdf',
                                      );
                                    } catch (e) {
                                      if (!context.mounted) return;
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(
                                              'Failed to generate receipt: $e'),
                                          backgroundColor:
                                              NexusTheme.errorRed,
                                          behavior:
                                              SnackBarBehavior.floating,
                                          shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(
                                                      12)),
                                        ),
                                      );
                                    }
                                  },
                            icon: const Icon(Icons.share_rounded, size: 20),
                            label: const Text(
                              'Share Receipt',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: NexusTheme.primaryBlue,
                              side: BorderSide(
                                color: NexusTheme.primaryBlue
                                    .withValues(alpha: 0.25),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),

                        // New Sale button
                        SizedBox(
                          width: 280,
                          height: 52,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  NexusTheme.accentGreen,
                                  NexusTheme.accentGreen
                                      .withValues(alpha: 0.85),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: [
                                BoxShadow(
                                  color: NexusTheme.accentGreen
                                      .withValues(alpha: 0.3),
                                  blurRadius: 14,
                                  offset: const Offset(0, 5),
                                ),
                              ],
                            ),
                            child: ElevatedButton.icon(
                              onPressed: () {
                                ref.read(checkoutProvider.notifier).reset();
                                context.go('/pos');
                              },
                              icon: const Icon(
                                  Icons.add_shopping_cart_rounded,
                                  size: 20),
                              label: const Text(
                                'New Sale',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.3,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                foregroundColor: Colors.white,
                                shadowColor: Colors.transparent,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
