import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../providers/dashboard_provider.dart';
import '../widgets/metric_card.dart';
import '../widgets/top_products_chart.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen>
    with SingleTickerProviderStateMixin {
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

  @override
  Widget build(BuildContext context) {
    final metricsAsync = ref.watch(dashboardMetricsProvider);

    return FadeTransition(
      opacity: _fadeAnimation,
      child: metricsAsync.when(
        data: (metrics) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                const Text(
                  'Dashboard',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: NexusTheme.textPrimary,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "Today's Overview",
                  style: TextStyle(
                    fontSize: 14,
                    color:
                        NexusTheme.textSecondary.withValues(alpha: 0.6),
                    fontWeight: FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 24),

                // Metric cards row
                Row(
                  children: [
                    Expanded(
                      child: MetricCard(
                        title: "Today's Revenue",
                        value: metrics.todaySales.toStringAsFixed(2),
                        subtitle: 'SAR',
                        icon: Icons.trending_up_rounded,
                        iconColor: NexusTheme.accentGreen,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: MetricCard(
                        title: "Today's Orders",
                        value: '${metrics.todayOrders}',
                        icon: Icons.receipt_long_rounded,
                        iconColor: NexusTheme.primaryBlue,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: MetricCard(
                        title: 'Average Order',
                        value: metrics.avgOrderValue.toStringAsFixed(2),
                        subtitle: 'SAR',
                        icon: Icons.analytics_rounded,
                        iconColor: NexusTheme.warningAmber,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Top products chart
                TopProductsChart(
                  products: metrics.topProducts
                      .map((p) => ChartItem(p.name, p.totalQuantity))
                      .toList(),
                ),
              ],
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Text('Error loading dashboard: $error'),
        ),
      ),
    );
  }
}
