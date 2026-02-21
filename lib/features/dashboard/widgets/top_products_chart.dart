import 'package:flutter/material.dart';

import '../../../app/theme.dart';

class TopProductsChart extends StatefulWidget {
  const TopProductsChart({super.key});

  @override
  State<TopProductsChart> createState() => _TopProductsChartState();
}

class _TopProductsChartState extends State<TopProductsChart>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  // Hardcoded top 5 products
  static const _products = [
    _ChartItem('Coca-Cola 330ml', 45),
    _ChartItem('Arabic Bread', 38),
    _ChartItem('KitKat 4-Finger', 32),
    _ChartItem('Aquafina Water 500ml', 28),
    _ChartItem("Lay's Classic Chips", 22),
  ];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    // Delay animation to play after metric cards
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final maxValue = _products.first.count;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: NexusTheme.surfaceWhite,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: NexusTheme.textSecondary.withValues(alpha: 0.06),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: NexusTheme.primaryBlue.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.bar_chart_rounded,
                  size: 20,
                  color: NexusTheme.primaryBlue,
                ),
              ),
              const SizedBox(width: 12),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Top Products',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: NexusTheme.textPrimary,
                      letterSpacing: -0.3,
                    ),
                  ),
                  Text(
                    'By units sold today',
                    style: TextStyle(
                      fontSize: 12,
                      color: NexusTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Chart bars
          ...List.generate(_products.length, (index) {
            final item = _products[index];
            final ratio = item.count / maxValue;

            // Stagger each bar animation
            final barAnimation = Tween<double>(begin: 0, end: ratio).animate(
              CurvedAnimation(
                parent: _controller,
                curve: Interval(
                  index * 0.1,
                  0.6 + index * 0.08,
                  curve: Curves.easeOutCubic,
                ),
              ),
            );

            return Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Row(
                children: [
                  // Rank number
                  SizedBox(
                    width: 24,
                    child: Text(
                      '${index + 1}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: NexusTheme.textSecondary
                            .withValues(alpha: 0.4),
                      ),
                    ),
                  ),

                  // Product name
                  SizedBox(
                    width: 160,
                    child: Text(
                      item.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: NexusTheme.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),

                  // Animated bar
                  Expanded(
                    child: AnimatedBuilder(
                      animation: barAnimation,
                      builder: (context, _) {
                        return Container(
                          height: 28,
                          decoration: BoxDecoration(
                            color: NexusTheme.backgroundOffWhite,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: FractionallySizedBox(
                              widthFactor: barAnimation.value,
                              child: Container(
                                height: 28,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      NexusTheme.primaryBlue
                                          .withValues(alpha: 0.7),
                                      NexusTheme.primaryBlue,
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                  boxShadow: [
                                    BoxShadow(
                                      color: NexusTheme.primaryBlue
                                          .withValues(alpha: 0.15),
                                      blurRadius: 6,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 12),

                  // Count
                  SizedBox(
                    width: 36,
                    child: Text(
                      '${item.count}',
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: NexusTheme.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _ChartItem {
  final String name;
  final int count;
  const _ChartItem(this.name, this.count);
}
