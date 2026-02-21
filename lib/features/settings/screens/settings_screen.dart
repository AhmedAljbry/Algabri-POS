import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../../shared/widgets/sync_indicator.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen>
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

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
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
              'Settings',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w900,
                color: NexusTheme.textPrimary,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Manage your store',
              style: TextStyle(
                fontSize: 14,
                color: NexusTheme.textSecondary.withValues(alpha: 0.6),
                fontWeight: FontWeight.w400,
              ),
            ),
            const SizedBox(height: 24),

            // Two-column layout for tablet
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Left column
                Expanded(
                  child: Column(
                    children: [
                      _buildSection(
                        title: 'Account',
                        icon: Icons.person_rounded,
                        children: [
                          _buildTile(
                            icon: Icons.email_outlined,
                            title: 'Email',
                            subtitle: 'owner@store.com',
                          ),
                          _buildTile(
                            icon: Icons.logout_rounded,
                            title: 'Logout',
                            iconColor: NexusTheme.errorRed,
                            onTap: () => _showSnackBar('Logout coming soon'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      _buildSection(
                        title: 'Cashier Profiles',
                        icon: Icons.group_rounded,
                        children: [
                          _buildCashierTile('Ahmed', true),
                          _buildCashierTile('Sara', true),
                          _buildTile(
                            icon: Icons.person_add_rounded,
                            title: 'Add Cashier',
                            iconColor: NexusTheme.primaryBlue,
                            onTap: () =>
                                _showSnackBar('Cashier management coming soon'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      _buildSection(
                        title: 'My PIN',
                        icon: Icons.pin_rounded,
                        children: [
                          _buildTile(
                            icon: Icons.lock_reset_rounded,
                            title: 'Change PIN',
                            trailing: const Icon(
                              Icons.chevron_right_rounded,
                              size: 20,
                              color: NexusTheme.textSecondary,
                            ),
                            onTap: () =>
                                _showSnackBar('PIN change coming soon'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 20),

                // Right column
                Expanded(
                  child: Column(
                    children: [
                      _buildSection(
                        title: 'Store Information',
                        icon: Icons.store_rounded,
                        children: [
                          _buildTile(
                            icon: Icons.storefront_rounded,
                            title: 'Store Name',
                            subtitle: 'My Retail Store',
                            onTap: () =>
                                _showSnackBar('Store editing coming soon'),
                          ),
                          _buildTile(
                            icon: Icons.location_on_outlined,
                            title: 'Address',
                            subtitle: 'Riyadh, Saudi Arabia',
                            onTap: () =>
                                _showSnackBar('Address editing coming soon'),
                          ),
                          _buildTile(
                            icon: Icons.receipt_outlined,
                            title: 'VAT Number',
                            subtitle: '300000000000003',
                            onTap: () =>
                                _showSnackBar('VAT editing coming soon'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      _buildSection(
                        title: 'Sync',
                        icon: Icons.cloud_sync_rounded,
                        children: [
                          _buildTile(
                            icon: Icons.cloud_done_rounded,
                            title: 'Status',
                            trailing: const SyncIndicator(),
                          ),
                          _buildTile(
                            icon: Icons.pending_actions_rounded,
                            title: 'Pending Items',
                            trailing: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: NexusTheme.accentGreen
                                    .withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                '0',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: NexusTheme.accentGreen,
                                ),
                              ),
                            ),
                          ),
                          _buildTile(
                            icon: Icons.schedule_rounded,
                            title: 'Last Synced',
                            subtitle: 'Feb 21, 2026, 2:30 PM',
                          ),
                          _buildActionTile(
                            label: 'Sync Now',
                            icon: Icons.sync_rounded,
                            color: NexusTheme.primaryBlue,
                            onTap: () => _showSnackBar('Sync coming soon'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      _buildSection(
                        title: 'Demo',
                        icon: Icons.science_rounded,
                        children: [
                          _buildTile(
                            icon: Icons.refresh_rounded,
                            title: 'Reset Demo Data',
                            iconColor: NexusTheme.warningAmber,
                            onTap: () =>
                                _showSnackBar('Demo reset coming soon'),
                          ),
                          _buildTile(
                            icon: Icons.exit_to_app_rounded,
                            title: 'Exit Demo',
                            iconColor: NexusTheme.errorRed,
                            onTap: () =>
                                _showSnackBar('Exit demo coming soon'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      _buildSection(
                        title: 'About',
                        icon: Icons.info_outline_rounded,
                        children: [
                          _buildTile(
                            icon: Icons.tag_rounded,
                            title: 'Version',
                            subtitle: '1.0.0',
                          ),
                          _buildTile(
                            icon: Icons.flutter_dash_rounded,
                            title: 'Nexus POS',
                            subtitle: 'Built with Flutter',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSection({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: NexusTheme.surfaceWhite,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: NexusTheme.textSecondary.withValues(alpha: 0.06),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: NexusTheme.primaryBlue.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    icon,
                    size: 18,
                    color: NexusTheme.primaryBlue.withValues(alpha: 0.6),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: NexusTheme.textPrimary,
                    letterSpacing: -0.2,
                  ),
                ),
              ],
            ),
          ),
          ...children,
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildTile({
    required IconData icon,
    required String title,
    String? subtitle,
    Color? iconColor,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Row(
            children: [
              Icon(
                icon,
                size: 20,
                color: iconColor ??
                    NexusTheme.textSecondary.withValues(alpha: 0.5),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: NexusTheme.textPrimary,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 12,
                          color: NexusTheme.textSecondary
                              .withValues(alpha: 0.6),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null) trailing,
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCashierTile(String name, bool isActive) {
    return _buildTile(
      icon: Icons.person_outline_rounded,
      title: name,
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: isActive
              ? NexusTheme.accentGreen.withValues(alpha: 0.08)
              : NexusTheme.textSecondary.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          isActive ? 'Active' : 'Inactive',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color:
                isActive ? NexusTheme.accentGreen : NexusTheme.textSecondary,
            letterSpacing: 0.3,
          ),
        ),
      ),
      onTap: () => _showSnackBar('Cashier editing coming soon'),
    );
  }

  Widget _buildActionTile({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: SizedBox(
        width: double.infinity,
        height: 44,
        child: OutlinedButton.icon(
          onPressed: onTap,
          icon: Icon(icon, size: 18),
          label: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: color,
            side: BorderSide(color: color.withValues(alpha: 0.2)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ),
    );
  }
}
