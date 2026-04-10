import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:printing/printing.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../app/theme.dart';
import '../../../core/models/order_model.dart';
import '../../../core/utils/pdf_generator.dart';
import '../../../core/utils/zatca_tlv.dart';
import '../../../data/local/database_provider.dart';
import '../providers/order_provider.dart';

class OrderDetailScreen extends ConsumerStatefulWidget {
  final String orderId;

  const OrderDetailScreen({super.key, required this.orderId});

  @override
  ConsumerState<OrderDetailScreen> createState() =>
      _OrderDetailScreenState();
}

class _OrderDetailScreenState extends ConsumerState<OrderDetailScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  String _storeName = 'Nexus POS';
  String _storeAddress = '';
  String _vatNumber = '';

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
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final repo = ref.read(settingsRepositoryProvider);
    final name = await repo.getStoreName();
    final address = await repo.getStoreAddress();
    final vat = await repo.getVatNumber();
    if (!mounted) return;
    setState(() {
      _storeName = name;
      _storeAddress = address;
      _vatNumber = vat;
    });
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime date) {
    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    final hour = date.hour > 12 ? date.hour - 12 : date.hour;
    final amPm = date.hour >= 12 ? 'PM' : 'AM';
    return '${months[date.month - 1]} ${date.day}, ${date.year}  '
        '${hour == 0 ? 12 : hour}:${date.minute.toString().padLeft(2, '0')} $amPm';
  }

  @override
  Widget build(BuildContext context) {
    final orderAsync = ref.watch(orderByIdProvider(widget.orderId));

    return FadeTransition(
      opacity: _fadeAnimation,
      child: orderAsync.when(
        data: (order) {
          if (order == null) {
            return const Center(
              child: Text(
                'Order not found',
                style: TextStyle(
                  fontSize: 16,
                  color: NexusTheme.textSecondary,
                ),
              ),
            );
          }
          return _buildOrderDetail(order);
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Text('Error loading order: $error'),
        ),
      ),
    );
  }

  Widget _buildOrderDetail(Order order) {
    return Column(
      children: [
        // Header
        Container(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
          child: Row(
            children: [
              GestureDetector(
                onTap: () => context.go('/orders'),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: NexusTheme.surfaceWhite,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: NexusTheme.textSecondary
                          .withValues(alpha: 0.1),
                    ),
                  ),
                  child: const Icon(
                    Icons.arrow_back_rounded,
                    size: 20,
                    color: NexusTheme.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              const Text(
                'Order Details',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: NexusTheme.textPrimary,
                  letterSpacing: -0.3,
                ),
              ),
            ],
          ),
        ),

        // Receipt card
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: Container(
                width: 440,
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  color: NexusTheme.surfaceWhite,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: NexusTheme.textSecondary
                        .withValues(alpha: 0.06),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Store name header
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            NexusTheme.primaryBlue,
                            NexusTheme.primaryBlue
                                .withValues(alpha: 0.8),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Center(
                        child: Text(
                          'N',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _storeName.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: NexusTheme.textPrimary,
                        letterSpacing: 1.5,
                      ),
                    ),
                    if (_storeAddress.isNotEmpty) ...[  
                      const SizedBox(height: 2),
                      Text(
                        _storeAddress,
                        style: const TextStyle(
                          fontSize: 12,
                          color: NexusTheme.textSecondary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                    if (_vatNumber.isNotEmpty) ...[  
                      Text(
                        'VAT #: $_vatNumber',
                        style: TextStyle(
                          fontSize: 11,
                          color: NexusTheme.textSecondary
                              .withValues(alpha: 0.6),
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),

                    // Invoice details
                    _buildReceiptRow(
                        'Invoice', order.invoiceNumber),
                    _buildReceiptRow(
                        'Date', _formatDate(order.createdAt)),
                    _buildReceiptRow('Cashier', order.cashierName),
                    const SizedBox(height: 16),

                    // Dashed divider
                    _buildDashedDivider(),
                    const SizedBox(height: 16),

                    // Items
                    ...order.items.map((item) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  item.productName,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: NexusTheme.textPrimary,
                                  ),
                                ),
                              ),
                              Text(
                                'x${item.quantity}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: NexusTheme.textSecondary
                                      .withValues(alpha: 0.6),
                                ),
                              ),
                              const SizedBox(width: 16),
                              SizedBox(
                                width: 70,
                                child: Text(
                                  item.subtotal.toStringAsFixed(2),
                                  textAlign: TextAlign.right,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: NexusTheme.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )),
                    const SizedBox(height: 12),

                    _buildDashedDivider(),
                    const SizedBox(height: 12),

                    // Totals
                    _buildTotalLine('Subtotal',
                        '${order.subtotal.toStringAsFixed(2)} SAR',
                        isSubtle: true),
                    const SizedBox(height: 4),
                    _buildTotalLine('VAT (15%)',
                        '${order.taxAmount.toStringAsFixed(2)} SAR',
                        isSubtle: true),
                    const SizedBox(height: 8),
                    _buildDashedDivider(),
                    const SizedBox(height: 8),
                    _buildTotalLine('TOTAL',
                        '${order.total.toStringAsFixed(2)} SAR'),
                    const SizedBox(height: 12),

                    _buildDashedDivider(),
                    const SizedBox(height: 12),

                    // Payment details
                    _buildTotalLine(
                      'Payment',
                      order.paymentMethod == 'cash'
                          ? 'Cash'
                          : 'Card',
                      isSubtle: true,
                    ),
                    if (order.amountReceived != null) ...[
                      const SizedBox(height: 4),
                      _buildTotalLine(
                        'Received',
                        '${order.amountReceived!.toStringAsFixed(2)} SAR',
                        isSubtle: true,
                      ),
                    ],
                    if (order.changeAmount != null &&
                        order.changeAmount! > 0) ...[
                      const SizedBox(height: 4),
                      _buildTotalLine(
                        'Change',
                        '${order.changeAmount!.toStringAsFixed(2)} SAR',
                        isSubtle: true,
                      ),
                    ],
                    const SizedBox(height: 20),

                    // ZATCA QR code
                    Builder(builder: (ctx) {
                      final qrData = ZatcaTlv.toBase64(
                        sellerName: _storeName,
                        vatNumber: _vatNumber,
                        timestamp:
                            order.createdAt.toUtc().toIso8601String(),
                        total: order.total.toStringAsFixed(2),
                        vatAmount:
                            order.taxAmount.toStringAsFixed(2),
                      );
                      return QrImageView(
                        data: qrData,
                        version: QrVersions.auto,
                        size: 100,
                        errorCorrectionLevel: QrErrorCorrectLevel.M,
                      );
                    }),
                    const SizedBox(height: 4),
                    Text(
                      'ZATCA QR',
                      style: TextStyle(
                        fontSize: 9,
                        color: NexusTheme.textSecondary
                            .withValues(alpha: 0.4),
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Thank you!',
                      style: TextStyle(
                        fontSize: 14,
                        color: NexusTheme.textSecondary
                            .withValues(alpha: 0.5),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Share Receipt button
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          try {
                            final bytes = await PdfGenerator.generate(
                              order: order,
                              storeName: _storeName,
                              storeAddress: _storeAddress,
                              vatNumber: _vatNumber,
                            );
                            await Printing.sharePdf(
                              bytes: bytes,
                              filename: '${order.invoiceNumber}.pdf',
                            );
                          } catch (e) {
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                    'Failed to generate receipt: $e'),
                                backgroundColor: NexusTheme.errorRed,
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(
                                    borderRadius:
                                        BorderRadius.circular(12)),
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.share_rounded,
                            size: 18),
                        label: const Text(
                          'Share Receipt',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: NexusTheme.primaryBlue,
                          side: BorderSide(
                            color: NexusTheme.primaryBlue
                                .withValues(alpha: 0.2),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildReceiptRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color:
                  NexusTheme.textSecondary.withValues(alpha: 0.6),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: NexusTheme.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTotalLine(String label, String value,
      {bool isSubtle = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: isSubtle ? 12 : 15,
            fontWeight: isSubtle ? FontWeight.w400 : FontWeight.w800,
            color: isSubtle
                ? NexusTheme.textSecondary.withValues(alpha: 0.6)
                : NexusTheme.textPrimary,
            letterSpacing: isSubtle ? 0 : 0.3,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: isSubtle ? 13 : 18,
            fontWeight:
                isSubtle ? FontWeight.w500 : FontWeight.w900,
            color: isSubtle
                ? NexusTheme.textSecondary.withValues(alpha: 0.7)
                : NexusTheme.primaryBlue,
          ),
        ),
      ],
    );
  }

  Widget _buildDashedDivider() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final dashCount = (constraints.maxWidth / 8).floor();
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(dashCount, (_) {
            return Container(
              width: 4,
              height: 1,
              color: NexusTheme.textSecondary
                  .withValues(alpha: 0.15),
            );
          }),
        );
      },
    );
  }
}
