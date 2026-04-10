import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_startup.dart';
import '../../../app/theme.dart';
import '../../../data/local/database_provider.dart';
import '../../../services/sync_service.dart';
import '../../../shared/widgets/sync_indicator.dart';
import '../../auth/providers/auth_provider.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  String _storeName = '';
  String _vatNumber = '';
  String _storeAddress = '';
  List<_CashierInfo> _cashiers = [];
  bool _isLoading = true;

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
    final settingsRepo = ref.read(settingsRepositoryProvider);
    final authRepo = ref.read(authRepositoryProvider);

    final storeName = await settingsRepo.getStoreName();
    final vatNumber = await settingsRepo.getVatNumber();
    final storeAddress = await settingsRepo.getStoreAddress();
    final cashiers = await authRepo.getAllCashiers();

    if (!mounted) return;
    setState(() {
      _storeName = storeName;
      _vatNumber = vatNumber;
      _storeAddress = storeAddress;
      _cashiers = cashiers
          .map((c) => _CashierInfo(id: c.id, name: c.name, isActive: c.isActive))
          .toList();
      _isLoading = false;
    });
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  void _showSnackBar(String message, {Color? color}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: color,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  // ─── Store info dialogs ──────────────────────────────────────────────────

  Future<void> _editStoreName() async {
    final controller = TextEditingController(text: _storeName);
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Store Name'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Enter store name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (result != null && result.isNotEmpty) {
      await ref.read(settingsRepositoryProvider).setStoreName(result);
      setState(() => _storeName = result);
      _showSnackBar('Store name updated', color: NexusTheme.accentGreen);
    }
  }

  Future<void> _editVatNumber() async {
    final controller = TextEditingController(text: _vatNumber);
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('VAT Number'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(hintText: 'Enter VAT number'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (result != null && result.isNotEmpty) {
      await ref.read(settingsRepositoryProvider).setVatNumber(result);
      setState(() => _vatNumber = result);
      _showSnackBar('VAT number updated', color: NexusTheme.accentGreen);
    }
  }

  Future<void> _editAddress() async {
    final controller = TextEditingController(text: _storeAddress);
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Store Address'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 2,
          decoration: const InputDecoration(
            hintText: 'e.g. Riyadh, Saudi Arabia',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (result != null) {
      await ref.read(settingsRepositoryProvider).setStoreAddress(result);
      setState(() => _storeAddress = result);
      _showSnackBar('Address updated', color: NexusTheme.accentGreen);
    }
  }

  // ─── Change PIN (for logged-in cashier) ─────────────────────────────────

  Future<void> _changePin() async {
    final authState = ref.read(authProvider);
    final cashierName = authState.currentCashierName;
    if (cashierName == null) {
      _showSnackBar('No cashier logged in', color: NexusTheme.errorRed);
      return;
    }

    final oldController = TextEditingController();
    final newController = TextEditingController();
    final confirmController = TextEditingController();

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Change PIN'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: oldController,
              keyboardType: TextInputType.number,
              maxLength: 4,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Current PIN'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: newController,
              keyboardType: TextInputType.number,
              maxLength: 4,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'New PIN (4 digits)'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: confirmController,
              keyboardType: TextInputType.number,
              maxLength: 4,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Confirm New PIN'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Change'),
          ),
        ],
      ),
    );

    if (result == true) {
      final oldPin = oldController.text.trim();
      final newPin = newController.text.trim();
      final confirm = confirmController.text.trim();

      if (newPin != confirm) {
        _showSnackBar('New PINs do not match', color: NexusTheme.errorRed);
        return;
      }
      try {
        await ref
            .read(authRepositoryProvider)
            .changePinForCashier(cashierName, oldPin, newPin);
        _showSnackBar('PIN changed successfully', color: NexusTheme.accentGreen);
      } catch (e) {
        _showSnackBar('$e', color: NexusTheme.errorRed);
      }
    }
  }

  // ─── Cashier management ──────────────────────────────────────────────────

  Future<void> _addCashier() async {
    final nameController = TextEditingController();
    final pinController = TextEditingController();
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Cashier'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Name',
                hintText: 'Enter cashier name',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: pinController,
              keyboardType: TextInputType.number,
              maxLength: 4,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'PIN',
                hintText: '4-digit PIN',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Create'),
          ),
        ],
      ),
    );
    if (result == true) {
      final name = nameController.text.trim();
      final pin = pinController.text.trim();
      try {
        await ref.read(authRepositoryProvider).createCashier(name, pin);
        _showSnackBar('Cashier "$name" created',
            color: NexusTheme.accentGreen);
        _loadSettings();
      } catch (e) {
        _showSnackBar('Error: $e', color: NexusTheme.errorRed);
      }
    }
  }

  void _showCashierActions(_CashierInfo cashier) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _CashierActionsSheet(
        cashier: cashier,
        onEditName: () {
          Navigator.pop(context);
          _editCashierName(cashier);
        },
        onResetPin: () {
          Navigator.pop(context);
          _resetCashierPin(cashier);
        },
        onToggleActive: () {
          Navigator.pop(context);
          if (cashier.isActive) {
            _deactivateCashier(cashier);
          } else {
            _reactivateCashier(cashier);
          }
        },
      ),
    );
  }

  Future<void> _editCashierName(_CashierInfo cashier) async {
    final controller = TextEditingController(text: cashier.name);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Cashier Name'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (result != null && result.isNotEmpty) {
      try {
        await ref
            .read(authRepositoryProvider)
            .updateCashierName(cashier.id, result);
        _showSnackBar('Name updated', color: NexusTheme.accentGreen);
        _loadSettings();
      } catch (e) {
        _showSnackBar('$e', color: NexusTheme.errorRed);
      }
    }
  }

  Future<void> _resetCashierPin(_CashierInfo cashier) async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Reset PIN for ${cashier.name}'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          maxLength: 4,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'New 4-digit PIN'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (result != null && result.isNotEmpty) {
      try {
        await ref
            .read(authRepositoryProvider)
            .resetCashierPin(cashier.id, result);
        _showSnackBar('PIN reset for ${cashier.name}',
            color: NexusTheme.accentGreen);
      } catch (e) {
        _showSnackBar('$e', color: NexusTheme.errorRed);
      }
    }
  }

  Future<void> _deactivateCashier(_CashierInfo cashier) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Deactivate Cashier'),
        content: Text(
            'Deactivate "${cashier.name}"? They will no longer appear on the PIN screen.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Deactivate',
                style: TextStyle(color: NexusTheme.errorRed)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      try {
        await ref
            .read(authRepositoryProvider)
            .deactivateCashier(cashier.id);
        _showSnackBar('${cashier.name} deactivated',
            color: NexusTheme.warningAmber);
        _loadSettings();
      } catch (e) {
        _showSnackBar('$e', color: NexusTheme.errorRed);
      }
    }
  }

  Future<void> _reactivateCashier(_CashierInfo cashier) async {
    try {
      await ref
          .read(authRepositoryProvider)
          .reactivateCashier(cashier.id);
      _showSnackBar('${cashier.name} reactivated',
          color: NexusTheme.accentGreen);
      _loadSettings();
    } catch (e) {
      _showSnackBar('$e', color: NexusTheme.errorRed);
    }
  }

  // ─── Demo ────────────────────────────────────────────────────────────────

  Future<void> _resetDemo() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset Demo Data'),
        content: const Text(
            'This will delete all data and re-seed with demo products and cashiers. Are you sure?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Reset',
                style: TextStyle(color: NexusTheme.errorRed)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      try {
        final demoService = ref.read(demoServiceProvider);
        await demoService.resetDemo();
        if (!mounted) return;
        _showSnackBar('Demo data reset successfully',
            color: NexusTheme.accentGreen);
        _loadSettings();
      } catch (e) {
        _showSnackBar('Error: $e', color: NexusTheme.errorRed);
      }
    }
  }

  // ─── Sync ────────────────────────────────────────────────────────────────

  Future<void> _triggerSyncNow() async {
    final service = ref.read(syncServiceProvider);
    if (service != null) {
      await service.syncAll(retryFailed: true);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Sync requested'),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
      return;
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Supabase not configured'),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  // ─── Build ───────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final isOwner = authState.role == 'owner' || authState.isDemo;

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
              isOwner ? 'Manage your store' : 'Account settings',
              style: TextStyle(
                fontSize: 14,
                color:
                    NexusTheme.textSecondary.withValues(alpha: 0.6),
                fontWeight: FontWeight.w400,
              ),
            ),
            const SizedBox(height: 24),

            if (isOwner)
              _buildOwnerSettings(authState)
            else
              _buildCashierSettings(authState),
          ],
        ),
      ),
    );
  }

  // ─── Owner layout ────────────────────────────────────────────────────────

  Widget _buildOwnerSettings(dynamic authState) {
    final isDemo = authState.isDemo == true;
    return Row(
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
                    icon: Icons.verified_user_rounded,
                    title: 'Current User',
                    subtitle: authState.currentCashierName ??
                        'Owner',
                    iconColor: NexusTheme.primaryBlue,
                  ),
                  _buildTile(
                    icon: Icons.logout_rounded,
                    title: 'Logout',
                    iconColor: NexusTheme.errorRed,
                    onTap: () {
                      ref.read(authProvider.notifier).logout();
                      context.go('/login');
                    },
                  ),
                ],
              ),
              const SizedBox(height: 16),

              _buildSection(
                title: 'Cashier Profiles',
                icon: Icons.group_rounded,
                children: [
                  ..._cashiers.map(
                    (cashier) => _buildCashierTile(cashier),
                  ),
                  _buildTile(
                    icon: Icons.person_add_rounded,
                    title: 'Add Cashier',
                    iconColor: NexusTheme.primaryBlue,
                    onTap: _addCashier,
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
                    onTap: _changePin,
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
                    subtitle: _storeName,
                    onTap: _editStoreName,
                  ),
                  _buildTile(
                    icon: Icons.location_on_outlined,
                    title: 'Address',
                    subtitle: _storeAddress.isEmpty
                        ? 'Tap to add address'
                        : _storeAddress,
                    onTap: _editAddress,
                  ),
                  _buildTile(
                    icon: Icons.receipt_outlined,
                    title: 'VAT Number',
                    subtitle: _vatNumber.isEmpty
                        ? 'Not set'
                        : _vatNumber,
                    onTap: _editVatNumber,
                  ),
                ],
              ),
              const SizedBox(height: 16),

              _buildSyncSection(),
              const SizedBox(height: 16),

              if (isDemo) ...[
                _buildSection(
                  title: 'Demo',
                  icon: Icons.science_rounded,
                  children: [
                    _buildTile(
                      icon: Icons.refresh_rounded,
                      title: 'Reset Demo Data',
                      iconColor: NexusTheme.warningAmber,
                      onTap: _resetDemo,
                    ),
                    _buildTile(
                      icon: Icons.exit_to_app_rounded,
                      title: 'Exit Demo',
                      iconColor: NexusTheme.errorRed,
                      onTap: () {
                        ref
                            .read(authProvider.notifier)
                            .logout();
                        context.go('/login');
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),
              ],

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
    );
  }

  // ─── Cashier layout ──────────────────────────────────────────────────────

  Widget _buildCashierSettings(dynamic authState) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            children: [
              _buildSection(
                title: 'Account',
                icon: Icons.person_rounded,
                children: [
                  _buildTile(
                    icon: Icons.badge_rounded,
                    title: 'Logged in as',
                    subtitle: authState.currentCashierName ?? 'Cashier',
                    iconColor: NexusTheme.primaryBlue,
                  ),
                  _buildTile(
                    icon: Icons.logout_rounded,
                    title: 'Lock / Switch User',
                    iconColor: NexusTheme.errorRed,
                    onTap: () {
                      ref.read(authProvider.notifier).logout();
                      context.go('/login');
                    },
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
                    onTap: _changePin,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 20),

        Expanded(
          child: Column(
            children: [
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
    );
  }

  // ─── Sync section ────────────────────────────────────────────────────────

  Widget _buildSyncSection() {
    final syncSnapshot = ref.watch(syncSnapshotProvider);
    final authState = ref.watch(authProvider);
    final isOwner = authState.role == 'owner' || authState.isDemo;
    final snapshot = syncSnapshot.maybeWhen(
      data: (value) => value,
      orElse: () => ref.read(syncServiceProvider)?.currentSnapshot ??
          const SyncSnapshot(),
    );

    return _buildSection(
      title: 'Sync',
      icon: Icons.cloud_sync_rounded,
      children: [
        _buildTile(
          icon: Icons.cloud_done_rounded,
          title: 'Status',
          trailing: SyncIndicator(
            status: _statusToString(snapshot.status),
            pendingCount: snapshot.pendingOperations,
          ),
        ),
        _buildTile(
          icon: Icons.pending_actions_rounded,
          title: 'Pending Orders',
          trailing: _buildCountPill(
            count: snapshot.pendingOrders,
            zeroColor: NexusTheme.accentGreen,
            nonZeroColor: NexusTheme.warningAmber,
          ),
        ),
        _buildTile(
          icon: Icons.sync_alt_rounded,
          title: 'Pending Operations',
          trailing: _buildCountPill(
            count: snapshot.pendingOperations,
            zeroColor: NexusTheme.accentGreen,
            nonZeroColor: NexusTheme.warningAmber,
          ),
        ),
        if (snapshot.failedOperations > 0)
          _buildTile(
            icon: Icons.error_outline_rounded,
            title: 'Failed Operations',
            trailing: _buildCountPill(
              count: snapshot.failedOperations,
              zeroColor: NexusTheme.accentGreen,
              nonZeroColor: NexusTheme.errorRed,
            ),
          ),
        _buildTile(
          icon: Icons.history_rounded,
          title: 'Last Sync',
          subtitle: _formatLastSync(snapshot.lastSyncAt),
        ),
        if (!snapshot.hasCloudSession &&
            snapshot.pendingOperations > 0 &&
            !snapshot.isDemo)
          _buildTile(
            icon: Icons.lock_outline_rounded,
            title: 'Cloud Session',
            subtitle: 'Owner login required to upload pending data',
          ),
        if (snapshot.lastError != null && snapshot.lastError!.isNotEmpty)
          _buildTile(
            icon: Icons.info_outline_rounded,
            title: 'Last Error',
            subtitle: snapshot.lastError,
          ),
        if (isOwner)
          _buildActionTile(
            label: 'Sync Now',
            icon: Icons.sync_rounded,
            color: NexusTheme.primaryBlue,
            onTap: _triggerSyncNow,
          ),
      ],
    );
  }

  // ─── Shared helpers ──────────────────────────────────────────────────────

  String _statusToString(SyncStatus status) {
    switch (status) {
      case SyncStatus.synced:
        return 'synced';
      case SyncStatus.syncing:
        return 'syncing';
      case SyncStatus.pending:
        return 'pending';
      case SyncStatus.offline:
        return 'offline';
      case SyncStatus.error:
        return 'error';
    }
  }

  String _formatLastSync(DateTime? lastSyncAt) {
    if (lastSyncAt == null) return 'No successful sync yet';

    final local = lastSyncAt.toLocal();
    final hour = local.hour > 12 ? local.hour - 12 : local.hour;
    final displayHour = hour == 0 ? 12 : hour;
    final amPm = local.hour >= 12 ? 'PM' : 'AM';
    return '${local.day}/${local.month}/${local.year} '
        '$displayHour:${local.minute.toString().padLeft(2, '0')} $amPm';
  }

  Widget _buildCountPill({
    required int count,
    required Color zeroColor,
    required Color nonZeroColor,
  }) {
    final color = count == 0 ? zeroColor : nonZeroColor;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '$count',
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: color,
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
          padding: const EdgeInsets.symmetric(
              horizontal: 20, vertical: 12),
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

  Widget _buildCashierTile(_CashierInfo cashier) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _showCashierActions(cashier),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Row(
            children: [
              Icon(
                cashier.isActive
                    ? Icons.person_rounded
                    : Icons.person_off_rounded,
                size: 20,
                color: cashier.isActive
                    ? NexusTheme.primaryBlue.withValues(alpha: 0.6)
                    : NexusTheme.textSecondary.withValues(alpha: 0.4),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  cashier.name,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: cashier.isActive
                        ? NexusTheme.textPrimary
                        : NexusTheme.textSecondary,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: cashier.isActive
                      ? NexusTheme.accentGreen.withValues(alpha: 0.08)
                      : NexusTheme.textSecondary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  cashier.isActive ? 'Active' : 'Inactive',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: cashier.isActive
                        ? NexusTheme.accentGreen
                        : NexusTheme.textSecondary,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.more_vert_rounded,
                size: 18,
                color: NexusTheme.textSecondary.withValues(alpha: 0.4),
              ),
            ],
          ),
        ),
      ),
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

// ─── Data classes ────────────────────────────────────────────────────────────

class _CashierInfo {
  final String id;
  final String name;
  final bool isActive;
  const _CashierInfo({
    required this.id,
    required this.name,
    required this.isActive,
  });
}

// ─── Cashier actions bottom sheet ────────────────────────────────────────────

class _CashierActionsSheet extends StatelessWidget {
  final _CashierInfo cashier;
  final VoidCallback onEditName;
  final VoidCallback onResetPin;
  final VoidCallback onToggleActive;

  const _CashierActionsSheet({
    required this.cashier,
    required this.onEditName,
    required this.onResetPin,
    required this.onToggleActive,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                children: [
                  const Icon(Icons.person_rounded, size: 20),
                  const SizedBox(width: 12),
                  Text(
                    cashier.name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: NexusTheme.textPrimary,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: cashier.isActive
                          ? NexusTheme.accentGreen.withValues(alpha: 0.1)
                          : NexusTheme.textSecondary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      cashier.isActive ? 'Active' : 'Inactive',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: cashier.isActive
                            ? NexusTheme.accentGreen
                            : NexusTheme.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 24),
            ListTile(
              leading: const Icon(Icons.edit_rounded),
              title: const Text('Edit Name'),
              onTap: onEditName,
            ),
            ListTile(
              leading: const Icon(Icons.lock_reset_rounded),
              title: const Text('Reset PIN'),
              onTap: onResetPin,
            ),
            ListTile(
              leading: Icon(
                cashier.isActive
                    ? Icons.person_off_rounded
                    : Icons.person_rounded,
                color: cashier.isActive
                    ? NexusTheme.errorRed
                    : NexusTheme.accentGreen,
              ),
              title: Text(
                cashier.isActive ? 'Deactivate' : 'Reactivate',
                style: TextStyle(
                  color: cashier.isActive
                      ? NexusTheme.errorRed
                      : NexusTheme.accentGreen,
                ),
              ),
              onTap: onToggleActive,
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
