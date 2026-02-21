import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../widgets/metric_card.dart';
import '../widgets/top_products_chart.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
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
    return FadeTransition(
      opacity: _fadeAnimation,
      child: SingleChildScrollView(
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
                color: NexusTheme.textSecondary.withValues(alpha: 0.6),
                fontWeight: FontWeight.w400,
              ),
            ),
            const SizedBox(height: 24),

            // Metric cards row
            const Row(
              children: [
                Expanded(
                  child: MetricCard(
                    title: "Today's Revenue",
                    value: '1,247.50',
                    subtitle: 'SAR',
                    icon: Icons.trending_up_rounded,
                    iconColor: NexusTheme.accentGreen,
                  ),
                ),
                SizedBox(width: 16),
                Expanded(
                  child: MetricCard(
                    title: "Today's Orders",
                    value: '23',
                    icon: Icons.receipt_long_rounded,
                    iconColor: NexusTheme.primaryBlue,
                  ),
                ),
                SizedBox(width: 16),
                Expanded(
                  child: MetricCard(
                    title: 'Average Order',
                    value: '54.24',
                    subtitle: 'SAR',
                    icon: Icons.analytics_rounded,
                    iconColor: NexusTheme.warningAmber,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Top products chart
            const TopProductsChart(),
          ],
        ),
      ),
    );
  }
}
