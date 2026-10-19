import 'package:drift/drift.dart' show Value;
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:installed_apps/installed_apps.dart';

import '../../../core/database/app_database.dart';
import '../../../core/widgets/app_app_bar.dart';
import '../../../core/widgets/installed_app_icon.dart';
import '../../../providers/dao_providers.dart';
import '../../../providers/financial_source_controller.dart';
import '../../../providers/transaction_controller.dart';

/// Accounts backed by an installed app store its package in the logo path,
/// e.g. `app://com.f1soft.esewa`.
const String _appLogoPrefix = 'app://';

/// Extracts the package name encoded in an `app://` logo path, or null when
/// the account is not backed by an installed app.
String? _packageFromLogoPath(String? logoPath) {
  if (logoPath == null || !logoPath.startsWith(_appLogoPrefix)) return null;

  final packageName = logoPath.substring(_appLogoPrefix.length);
  return packageName.isEmpty ? null : packageName;
}

/// Scalloped "cookie" shape used for badges (Material 3 Expressive look).
const _scallop = StarBorder(
  points: 8,
  innerRadiusRatio: 0.88,
  pointRounding: 0.5,
  valleyRounding: 0.5,
);

const _kSheetShape = RoundedRectangleBorder(
  borderRadius: BorderRadius.vertical(top: Radius.circular(36)),
);

/// Large outer corners on the first/last row, small ones in between.
BorderRadius _groupRadius(int index, int count) {
  const outer = Radius.circular(28);
  const inner = Radius.circular(8);
  final isFirst = index == 0;
  final isLast = index == count - 1;

  return BorderRadius.only(
    topLeft: isFirst ? outer : inner,
    topRight: isFirst ? outer : inner,
    bottomLeft: isLast ? outer : inner,
    bottomRight: isLast ? outer : inner,
  );
}

String _accountTypeLabel(String type) {
  return switch (type) {
    'bank' => 'Bank account',
    'wallet' => 'Digital wallet',
    'cash' => 'Cash',
    _ => type,
  };
}

IconData _accountTypeIcon(String type) {
  return switch (type) {
    'bank' => Icons.account_balance_rounded,
    'wallet' => Icons.account_balance_wallet_rounded,
    'cash' => Icons.payments_rounded,
    _ => Icons.account_balance_outlined,
  };
}

class AccountsPage extends ConsumerStatefulWidget {
  const AccountsPage({super.key});

  @override
  ConsumerState<AccountsPage> createState() => _AccountsPageState();
}

class _AccountsPageState extends ConsumerState<AccountsPage> {
  static const int _unassigned = -1;

  bool _isLoading = true;
  bool _isLoadingApps = false;
  String? _error;

  List<dynamic> _providers = [];
  List<dynamic> _financialSources = [];
  List<AppInfo> _installedApps = [];

  final Map<int, int> _assignments = {};
  final Set<int> _savingProviderIds = {};

  @override
  void initState() {
    super.initState();
    _loadData();
    _loadInstalledApps();
  }

  Future<void> _loadData() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }

    try {
      final providerDao = ref.read(smsProviderDaoProvider);
      final sourceDao = ref.read(financialSourceDaoProvider);

      final providers = await providerDao.getAllProviders();
      final sources = await sourceDao.getActiveSources();

      if (!mounted) return;

      setState(() {
        _providers = providers;
        _financialSources = sources;
        _assignments.clear();

        for (final provider in providers) {
          _assignments[provider.id] = provider.financialSourceId ?? _unassigned;
        }

        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _loadInstalledApps() async {
    if (mounted) {
      setState(() => _isLoadingApps = true);
    }

    try {
      // Names and packages only. Icons are fetched per package by
      // [InstalledAppIcon] when a row is actually drawn, because decoding
      // every installed app's icon up front is a heavy CPU and memory spike.
      final apps = await InstalledApps.getInstalledApps(
        excludeSystemApps: true,
        excludeNonLaunchableApps: true,
        withIcon: false,
        detectPlatformType: false,
      );

      apps.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

      if (!mounted) return;

      setState(() {
        _installedApps = apps;
        _isLoadingApps = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoadingApps = false);
    }
  }

  Future<void> _assignBank({
    required int providerId,
    required String senderId,
    required int selectedSourceId,
  }) async {
    if (_savingProviderIds.contains(providerId)) return;

    final previousValue = _assignments[providerId] ?? _unassigned;

    setState(() {
      _assignments[providerId] = selectedSourceId;
      _savingProviderIds.add(providerId);
    });

    final financialSourceId = selectedSourceId == _unassigned
        ? null
        : selectedSourceId;

    try {
      await ref
          .read(smsProviderDaoProvider)
          .assignFinancialSource(
        providerId: providerId,
        financialSourceId: financialSourceId,
      );

      // Link transactions that were imported before this sender was mapped so
      // the change shows up immediately instead of after the next sync.
      final relinked = await ref
          .read(transactionDaoProvider)
          .linkSmsTransactionsForSender(
        senderId: senderId,
        financialSourceId: financialSourceId,
      );

      ref.read(transactionControllerProvider).refreshTransactionProviders();

      if (!mounted) return;

      _snack(
        context,
        relinked > 0
            ? 'Account assignment saved. $relinked transaction(s) linked.'
            : 'Account assignment saved.',
      );
    } catch (e) {
      if (!mounted) return;

      setState(() => _assignments[providerId] = previousValue);
      _snack(context, 'Could not save assignment: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() => _savingProviderIds.remove(providerId));
      }
    }
  }

  Future<void> _showLinkSheet(dynamic provider) async {
    final providerId = provider.id as int;
    final selectedSourceId = _assignments[providerId] ?? _unassigned;

    final availableSources = _financialSources
        .where((s) => s.isActive == true)
        .toList();

    final selected = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: _sheetColor(context),
      shape: _kSheetShape,
      showDragHandle: false,
      builder: (_) => _LinkAccountSheet(
        providerName: provider.displayName as String,
        senderId: provider.senderId as String,
        sources: availableSources,
        selectedSourceId: selectedSourceId,
        unassignedValue: _unassigned,
        onSelect: (value) => Navigator.of(context).pop(value),
      ),
    );

    if (selected == null || !mounted) return;
    if (selected == selectedSourceId) return;

    await _assignBank(
      providerId: providerId,
      senderId: provider.senderId as String,
      selectedSourceId: selected,
    );
  }

  AppInfo? _matchInstalledApp(String? logoPath) {
    final packageName = _packageFromLogoPath(logoPath);
    if (packageName == null) return null;

    for (final app in _installedApps) {
      if (app.packageName == packageName) return app;
    }

    return null;
  }

  /// Opens the account form. Pass [existing] to edit an account instead of
  /// creating a new one.
  Future<void> _showAccountSheet({dynamic existing}) async {
    final source = existing as FinancialSource?;

    final result = await showModalBottomSheet<_AccountFormData>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: _sheetColor(context),
      shape: _kSheetShape,
      showDragHandle: false,
      builder: (_) => _AccountSheet(
        existing: source,
        initialApp: _matchInstalledApp(source?.logoPath),
        isLoadingApps: _isLoadingApps,
        onPickApp: _showAppPicker,
      ),
    );

    if (result == null || !mounted) return;

    if (source == null) {
      await _createAccount(result);
    } else {
      await _updateAccount(source, result);
    }
  }

  Future<void> _createAccount(_AccountFormData result) async {
    try {
      final now = DateTime.now();
      final logoPath = result.logoPath;
      final packageName = _packageFromLogoPath(logoPath);

      final sourceId = await ref
          .read(financialSourceDaoProvider)
          .insertSource(
        FinancialSourcesCompanion.insert(
          name: result.name,
          type: result.type,
          logoPath: Value(logoPath),
          createdAt: now,
          updatedAt: now,
        ),
      );

      // Link wallet notifications that were imported before this app was
      // attached to an account, so they show up immediately instead of staying
      // hidden forever. Mirrors the SMS sender relink below.
      if (packageName != null) {
        await ref
            .read(transactionDaoProvider)
            .linkNotificationTransactionsForPackage(
          packageName: packageName,
          financialSourceId: sourceId,
        );
      }

      if (!mounted) return;

      await _loadData();

      if (!mounted) return;

      _snack(context, '${result.name} account created.');
    } catch (e) {
      if (!mounted) return;
      _snack(context, 'Could not create account: $e', isError: true);
    }
  }

  Future<void> _updateAccount(
      FinancialSource existing,
      _AccountFormData result,
      ) async {
    try {
      final previousPackage = _packageFromLogoPath(existing.logoPath);
      final newPackage = _packageFromLogoPath(result.logoPath);

      final updated = existing.copyWithCompanion(
        FinancialSourcesCompanion(
          name: Value(result.name),
          type: Value(result.type),
          logoPath: Value(result.logoPath),
          updatedAt: Value(DateTime.now()),
        ),
      );

      await ref
          .read(financialSourceControllerProvider)
          .updateFinancialSource(updated.toCompanion(false));

      // When the account is pointed at a different app, link that app's wallet
      // notifications so they show up immediately, matching the add flow.
      if (newPackage != null && newPackage != previousPackage) {
        await ref
            .read(transactionDaoProvider)
            .linkNotificationTransactionsForPackage(
          packageName: newPackage,
          financialSourceId: existing.id,
        );
      }

      if (!mounted) return;

      await _loadData();

      if (!mounted) return;

      _snack(context, '${result.name} account updated.');
    } catch (e) {
      if (!mounted) return;
      _snack(context, 'Could not update account: $e', isError: true);
    }
  }

  Future<void> _deleteAccount(dynamic source) async {
    final account = source as FinancialSource;
    final scheme = Theme.of(context).colorScheme;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: Icon(Icons.delete_outline_rounded, size: 30, color: scheme.error),
        title: const Text(
          'Delete account?',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        content: Text(
          '"${account.name}" will be removed. Its transactions are kept but '
              'will no longer appear in lists, and SMS senders linked to it '
              'become unassigned.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(backgroundColor: scheme.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await ref
          .read(financialSourceControllerProvider)
          .deleteFinancialSource(account.id);

      ref.read(transactionControllerProvider).refreshTransactionProviders();

      if (!mounted) return;

      await _loadData();

      if (!mounted) return;

      _snack(context, '${account.name} account deleted.');
    } catch (e) {
      if (!mounted) return;
      _snack(context, 'Could not delete account: $e', isError: true);
    }
  }

  Future<AppInfo?> _showAppPicker() async {
    if (_installedApps.isEmpty) {
      if (_isLoadingApps) {
        _snack(context, 'Installed apps are still loading.');
      } else {
        _snack(
          context,
          'Could not load installed apps. Try refreshing.',
          isError: true,
        );
      }
      return null;
    }

    final selected = await showModalBottomSheet<AppInfo>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: _sheetColor(context),
      shape: _kSheetShape,
      showDragHandle: false,
      builder: (_) => _AppPickerSheet(installedApps: _installedApps),
    );

    return selected;
  }

  Widget _buildAccountIcon(dynamic source, {double size = 48}) {
    final packageName = _packageFromLogoPath(source.logoPath as String?);

    // Resolved per package and cached, instead of walking the installed-app
    // list and decoding its icons just to draw a single row.
    if (packageName != null) {
      return InstalledAppIcon(
        packageName: packageName,
        size: size,
        borderRadius: BorderRadius.circular(16),
        fallback: _typedAccountIcon(source.type as String, size: size),
      );
    }

    return _typedAccountIcon(source.type as String, size: size);
  }

  Widget _typedAccountIcon(String type, {required double size}) {
    final scheme = Theme.of(context).colorScheme;

    return _ScallopBadge(
      icon: _accountTypeIcon(type),
      accent: scheme.primary,
      size: size,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppAppBar(
        title: 'Accounts',
        actions: [
          IconButton(
            onPressed: _isLoading ? null : _loadData,
            tooltip: 'Refresh accounts',
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAccountSheet(),
        backgroundColor: scheme.primaryContainer,
        foregroundColor: scheme.onPrimaryContainer,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Add account',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final muted = scheme.onSurfaceVariant;

    if (_isLoading) {
      return Center(child: CircularProgressIndicator(color: scheme.primary));
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 84,
                height: 84,
                decoration: ShapeDecoration(
                  color: scheme.errorContainer,
                  shape: _scallop,
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.error_outline_rounded,
                  size: 36,
                  color: scheme.onErrorContainer,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Could not load accounts',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(color: muted),
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: _loadData,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Try again'),
              ),
            ],
          ),
        ),
      );
    }

    final bottomInset = MediaQuery.of(context).padding.bottom;
    final linkedSenders = _assignments.values
        .where((v) => v != _unassigned)
        .length;

    return RefreshIndicator(
      color: scheme.primary,
      onRefresh: _loadData,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(20, 8, 20, 110 + bottomInset),
        children: [
          // ── Headline ──────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your money, sorted.',
                  style: theme.textTheme.displaySmall?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -1,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Banks, wallets and cash, all in one place.',
                  style: theme.textTheme.bodyLarge?.copyWith(color: muted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          if (_financialSources.isEmpty)
            _buildNoAccountsState(context)
          else ...[
            _SummaryCard(
              total: _financialSources.length,
              banks: _financialSources.where((s) => s.type == 'bank').length,
              wallets: _financialSources
                  .where((s) => s.type == 'wallet')
                  .length,
              cash: _financialSources.where((s) => s.type == 'cash').length,
              linkedSenders: linkedSenders,
              totalSenders: _providers.length,
            ),
            const SizedBox(height: 28),
            _SectionLabel(
              label: 'Your accounts',
              count: _financialSources.length,
            ),
            const SizedBox(height: 10),
            for (int i = 0; i < _financialSources.length; i++) ...[
              _buildAccountTile(
                context,
                _financialSources[i],
                _groupRadius(i, _financialSources.length),
              ),
              if (i != _financialSources.length - 1) const SizedBox(height: 3),
            ],
          ],

          const SizedBox(height: 28),
          _SectionLabel(label: 'SMS sender mapping', count: _providers.length),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              'Link each SMS sender to the account where its transactions belong.',
              style: theme.textTheme.bodySmall?.copyWith(
                height: 1.45,
                color: muted,
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (_providers.isEmpty)
            _buildEmptyProvidersState(context)
          else
            _buildLinkSenderPrompt(context),
        ],
      ),
    );
  }

  Widget _buildAccountTile(
      BuildContext context,
      dynamic source,
      BorderRadius borderRadius,
      ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final account = source as FinancialSource;

    return Material(
      color: scheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(borderRadius: borderRadius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _showAccountSheet(existing: account),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 6, 12),
          child: Row(
            children: [
              _buildAccountIcon(account),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      account.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _accountTypeLabel(account.type),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<_AccountAction>(
                tooltip: 'Account options',
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                icon: Icon(
                  Icons.more_vert_rounded,
                  color: scheme.onSurfaceVariant,
                  size: 22,
                ),
                onSelected: (action) {
                  switch (action) {
                    case _AccountAction.edit:
                      _showAccountSheet(existing: account);
                    case _AccountAction.delete:
                      _deleteAccount(account);
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: _AccountAction.edit,
                    child: Row(
                      children: [
                        Icon(Icons.edit_outlined, size: 20),
                        SizedBox(width: 12),
                        Text('Edit'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: _AccountAction.delete,
                    child: Row(
                      children: [
                        Icon(
                          Icons.delete_outline_rounded,
                          size: 20,
                          color: scheme.error,
                        ),
                        const SizedBox(width: 12),
                        Text('Delete', style: TextStyle(color: scheme.error)),
                      ],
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

  Widget _buildNoAccountsState(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Material(
      color: scheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(36)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 24),
        child: Column(
          children: [
            Container(
              width: 92,
              height: 92,
              decoration: ShapeDecoration(
                color: scheme.primary.withValues(alpha: 0.16),
                shape: _scallop,
              ),
              alignment: Alignment.center,
              child: Icon(
                Icons.account_balance_wallet_outlined,
                color: scheme.primary,
                size: 38,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'No accounts yet',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Create your first bank, wallet, or cash account.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () => _showAccountSheet(),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Create account'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyProvidersState(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Material(
      color: scheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            _ScallopBadge(
              icon: Icons.mark_email_unread_outlined,
              accent: scheme.onSurfaceVariant,
              size: 46,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                'No SMS senders discovered yet. Run SMS inbox sync, then refresh this page.',
                style: theme.textTheme.bodySmall?.copyWith(
                  height: 1.4,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLinkSenderPrompt(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Material(
      color: scheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _showAllSendersSheet(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              _ScallopBadge(
                icon: Icons.link_rounded,
                accent: scheme.primary,
                size: 46,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Link a sender',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${_providers.length} sender(s) discovered · tap to map',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_rounded,
                color: scheme.onSurfaceVariant,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showAllSendersSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: _sheetColor(context),
      shape: _kSheetShape,
      showDragHandle: false,
      builder: (_) => SafeArea(
        child: _AllSendersSheet(
          providers: _providers,
          assignments: _assignments,
          unassignedValue: _unassigned,
          financialSources: _financialSources,
          savingProviderIds: _savingProviderIds,
          onLink: (provider) => _showLinkSheet(provider),
        ),
      ),
    );
  }

  Color _sheetColor(BuildContext context) {
    return Theme.of(context).colorScheme.surfaceContainerLow;
  }

  void _snack(BuildContext context, String message, {bool isError = false}) {
    final scheme = Theme.of(context).colorScheme;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(
                isError
                    ? Icons.error_outline_rounded
                    : Icons.check_circle_outline_rounded,
                color: isError
                    ? scheme.onErrorContainer
                    : scheme.onPrimaryContainer,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(
                    color: isError
                        ? scheme.onErrorContainer
                        : scheme.onPrimaryContainer,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: isError
              ? scheme.errorContainer
              : scheme.primaryContainer,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
      );
  }
}

enum _AccountAction { edit, delete }

class _AccountFormData {
  final String name;
  final String type;
  final String? logoPath;

  const _AccountFormData({
    required this.name,
    required this.type,
    required this.logoPath,
  });
}

// ─────────────────────────────────────────────────────────────────────────
// Shared building blocks
// ─────────────────────────────────────────────────────────────────────────

class _ScallopBadge extends StatelessWidget {
  final IconData icon;
  final Color accent;
  final double size;

  /// Solid fill with [onAccent] glyph, used for selected states.
  final bool solid;
  final Color? onAccent;

  const _ScallopBadge({
    required this.icon,
    required this.accent,
    required this.size,
    this.solid = false,
    this.onAccent,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: size,
      height: size,
      decoration: ShapeDecoration(
        color: solid ? accent : accent.withValues(alpha: isDark ? 0.24 : 0.14),
        shape: _scallop,
      ),
      alignment: Alignment.center,
      child: Icon(
        icon,
        size: size * 0.46,
        color: solid ? (onAccent ?? Colors.white) : accent,
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;
  final int count;

  const _SectionLabel({required this.label, required this.count});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final m3e = M3ETheme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: m3e.typography.emphasized.titleSmall.copyWith(
                color: scheme.primary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              '$count',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: scheme.onPrimaryContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _InfoPill({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final labelStyle = M3ETheme.of(context).typography.emphasized.labelSmall;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 6),
          Text(label, style: labelStyle.copyWith(color: color)),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final int total;
  final int banks;
  final int wallets;
  final int cash;
  final int linkedSenders;
  final int totalSenders;

  const _SummaryCard({
    required this.total,
    required this.banks,
    required this.wallets,
    required this.cash,
    required this.linkedSenders,
    required this.totalSenders,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final m3e = M3ETheme.of(context);
    final onContainer = scheme.onTertiaryContainer;

    return M3ECard(
      variant: M3ECardVariant.filled,
      color: scheme.tertiaryContainer,
      expanded: true,
      borderRadius: const BorderRadius.all(Radius.circular(36)),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total accounts',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: onContainer.withValues(alpha: 0.8),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$total',
                      style: m3e.typography.emphasized.headlineSmall.copyWith(
                        color: onContainer,
                        fontSize: 44,
                        letterSpacing: -1,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 92,
                height: 92,
                decoration: ShapeDecoration(
                  color: scheme.tertiary,
                  shape: _scallop,
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.account_balance_wallet_rounded,
                  size: 40,
                  color: scheme.onTertiary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (banks > 0)
                _InfoPill(
                  icon: Icons.account_balance_rounded,
                  label: '$banks bank',
                  color: onContainer,
                ),
              if (wallets > 0)
                _InfoPill(
                  icon: Icons.account_balance_wallet_rounded,
                  label: '$wallets wallet',
                  color: onContainer,
                ),
              if (cash > 0)
                _InfoPill(
                  icon: Icons.payments_rounded,
                  label: '$cash cash',
                  color: onContainer,
                ),
              if (totalSenders > 0)
                _InfoPill(
                  icon: Icons.link_rounded,
                  label: '$linkedSenders/$totalSenders senders linked',
                  color: onContainer,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SheetHandle extends StatelessWidget {
  const _SheetHandle();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Center(
      child: Container(
        width: 40,
        height: 4,
        decoration: BoxDecoration(
          color: scheme.onSurfaceVariant.withValues(alpha: 0.4),
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}

class _SheetHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool showClose;

  const _SheetHeader({
    required this.title,
    this.subtitle,
    this.showClose = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.4,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 4),
                Text(
                  subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (showClose)
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            tooltip: 'Close',
            style: IconButton.styleFrom(
              backgroundColor: scheme.surfaceContainerHighest,
              foregroundColor: scheme.onSurface,
              fixedSize: const Size(44, 44),
              shape: const CircleBorder(),
            ),
            icon: const Icon(Icons.close_rounded, size: 22),
          ),
      ],
    );
  }
}

class _PillSearchField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  const _PillSearchField({
    required this.controller,
    required this.hint,
    required this.onChanged,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    OutlineInputBorder border([BorderSide side = BorderSide.none]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: side,
        );

    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: const Icon(Icons.search_rounded),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
          tooltip: 'Clear',
          icon: const Icon(Icons.close_rounded),
          onPressed: onClear,
        ),
        filled: true,
        fillColor: scheme.surfaceContainerHigh,
        contentPadding: const EdgeInsets.symmetric(vertical: 16),
        border: border(),
        enabledBorder: border(),
        focusedBorder: border(BorderSide(color: scheme.primary, width: 2)),
      ),
    );
  }
}

/// Selectable row with a scalloped badge; the selected row is filled.
class _OptionTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final BorderRadius borderRadius;
  final VoidCallback onTap;

  const _OptionTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.borderRadius,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final bg = selected ? scheme.primaryContainer : scheme.surfaceContainerHigh;
    final fg = selected ? scheme.onPrimaryContainer : scheme.onSurface;
    final fgMuted = selected
        ? scheme.onPrimaryContainer.withValues(alpha: 0.78)
        : scheme.onSurfaceVariant;

    return Semantics(
      button: true,
      selected: selected,
      label: title,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(color: bg, borderRadius: borderRadius),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: borderRadius,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  _ScallopBadge(
                    icon: icon,
                    accent: scheme.primary,
                    onAccent: scheme.onPrimary,
                    solid: selected,
                    size: 46,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: fg,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: fgMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOut,
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: selected ? scheme.primary : Colors.transparent,
                    ),
                    child: selected
                        ? Icon(
                      Icons.check_rounded,
                      size: 16,
                      color: scheme.onPrimary,
                    )
                        : null,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Sheets
// ─────────────────────────────────────────────────────────────────────────

class _AllSendersSheet extends StatefulWidget {
  final List<dynamic> providers;
  final Map<int, int> assignments;
  final int unassignedValue;
  final List<dynamic> financialSources;
  final Set<int> savingProviderIds;
  final ValueChanged<dynamic> onLink;

  const _AllSendersSheet({
    required this.providers,
    required this.assignments,
    required this.unassignedValue,
    required this.financialSources,
    required this.savingProviderIds,
    required this.onLink,
  });

  @override
  State<_AllSendersSheet> createState() => _AllSendersSheetState();
}

class _AllSendersSheetState extends State<_AllSendersSheet> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<dynamic> get _filteredProviders {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) return widget.providers;

    return widget.providers.where((provider) {
      final displayName = (provider.displayName as String).toLowerCase();
      final senderId = (provider.senderId as String).toLowerCase();
      return displayName.contains(query) || senderId.contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final media = MediaQuery.of(context);
    final bottomInset = media.viewInsets.bottom;
    final maxHeight = (media.size.height * 0.75 - bottomInset).clamp(
      200.0,
      media.size.height,
    );

    final filtered = _filteredProviders;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            const _SheetHandle(),
            const SizedBox(height: 18),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _SheetHeader(
                title: 'Link SMS senders',
                subtitle:
                '${filtered.length} of ${widget.providers.length} senders',
                showClose: true,
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _PillSearchField(
                controller: _searchController,
                hint: 'Search by sender name or ID',
                onChanged: (_) => setState(() {}),
                onClear: () {
                  _searchController.clear();
                  setState(() {});
                },
              ),
            ),
            const SizedBox(height: 16),
            Flexible(
              child: filtered.isEmpty
                  ? _buildEmptySearchState(scheme)
                  : ListView.builder(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: filtered.length,
                itemBuilder: (context, index) {
                  final provider = filtered[index];
                  return Padding(
                    padding: EdgeInsets.only(
                      bottom: index == filtered.length - 1 ? 0 : 3,
                    ),
                    child: _AllSenderCard(
                      provider: provider,
                      selectedSourceId:
                      widget.assignments[provider.id as int] ??
                          widget.unassignedValue,
                      financialSources: widget.financialSources,
                      savingProviderIds: widget.savingProviderIds,
                      unassignedValue: widget.unassignedValue,
                      borderRadius: _groupRadius(index, filtered.length),
                      onTap: () => widget.onLink(provider),
                    ),
                  );
                },
              ),
            ),
            SizedBox(height: MediaQuery.of(context).padding.bottom + 12),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptySearchState(ColorScheme scheme) {
    final theme = Theme.of(context);
    final hasQuery = _searchController.text.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 16, 32, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: ShapeDecoration(
              color: scheme.primary.withValues(alpha: 0.14),
              shape: _scallop,
            ),
            alignment: Alignment.center,
            child: Icon(
              Icons.search_off_rounded,
              color: scheme.primary,
              size: 32,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            hasQuery ? 'No matching senders' : 'No senders discovered yet',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            hasQuery
                ? 'Try a different search term.'
                : 'Run SMS inbox sync to discover senders.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _AllSenderCard extends StatelessWidget {
  final dynamic provider;
  final int selectedSourceId;
  final List<dynamic> financialSources;
  final Set<int> savingProviderIds;
  final int unassignedValue;
  final BorderRadius borderRadius;
  final VoidCallback onTap;

  const _AllSenderCard({
    required this.provider,
    required this.selectedSourceId,
    required this.financialSources,
    required this.savingProviderIds,
    required this.unassignedValue,
    required this.borderRadius,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final providerId = provider.id as int;
    final isSaving = savingProviderIds.contains(providerId);

    dynamic linkedSource;
    if (selectedSourceId != unassignedValue) {
      for (final s in financialSources) {
        if (s.id == selectedSourceId) {
          linkedSource = s;
          break;
        }
      }
    }

    final isLinked = linkedSource != null;

    return Material(
      color: scheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(borderRadius: borderRadius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: isSaving ? null : onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              _ScallopBadge(
                icon: Icons.sms_outlined,
                accent: scheme.primary,
                size: 48,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      provider.displayName as String,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      provider.senderId as String,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isLinked
                            ? scheme.primaryContainer
                            : scheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isLinked
                                ? Icons.link_rounded
                                : Icons.link_off_rounded,
                            size: 13,
                            color: isLinked
                                ? scheme.onPrimaryContainer
                                : scheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              isLinked
                                  ? 'Linked to ${linkedSource.name as String}'
                                  : 'Not linked',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: isLinked
                                    ? scheme.onPrimaryContainer
                                    : scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (isSaving)
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: scheme.primary,
                  ),
                )
              else
                Icon(
                  Icons.arrow_forward_rounded,
                  color: scheme.onSurfaceVariant,
                  size: 20,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LinkAccountSheet extends StatelessWidget {
  final String providerName;
  final String senderId;
  final List<dynamic> sources;
  final int selectedSourceId;
  final int unassignedValue;
  final ValueChanged<int> onSelect;

  const _LinkAccountSheet({
    required this.providerName,
    required this.senderId,
    required this.sources,
    required this.selectedSourceId,
    required this.unassignedValue,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final count = sources.length + 1;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _SheetHandle(),
            const SizedBox(height: 18),
            _SheetHeader(
              title: 'Link SMS sender',
              subtitle: '$providerName · $senderId',
            ),
            const SizedBox(height: 18),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                children: [
                  _OptionTile(
                    title: 'Not assigned',
                    subtitle: 'Leave this sender unlinked',
                    icon: Icons.link_off_rounded,
                    selected: selectedSourceId == unassignedValue,
                    borderRadius: _groupRadius(0, count),
                    onTap: () => onSelect(unassignedValue),
                  ),
                  for (int i = 0; i < sources.length; i++) ...[
                    const SizedBox(height: 3),
                    _OptionTile(
                      title: sources[i].name as String,
                      subtitle: _accountTypeLabel(sources[i].type as String),
                      icon: _accountTypeIcon(sources[i].type as String),
                      selected: selectedSourceId == sources[i].id,
                      borderRadius: _groupRadius(i + 1, count),
                      onTap: () => onSelect(sources[i].id as int),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AccountSheet extends StatefulWidget {
  final FinancialSource? existing;
  final AppInfo? initialApp;
  final bool isLoadingApps;
  final Future<AppInfo?> Function() onPickApp;

  const _AccountSheet({
    required this.existing,
    required this.initialApp,
    required this.isLoadingApps,
    required this.onPickApp,
  });

  @override
  State<_AccountSheet> createState() => _AccountSheetState();
}

class _AccountSheetState extends State<_AccountSheet> {
  late final TextEditingController _nameController;
  final _formKey = GlobalKey<FormState>();

  late String _type;
  AppInfo? _selectedApp;
  String? _logoPath;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();

    final existing = widget.existing;

    _nameController = TextEditingController(text: existing?.name ?? '');
    _type = existing?.type ?? 'bank';
    _selectedApp = widget.initialApp;
    _logoPath = existing?.logoPath;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final maxHeight = MediaQuery.of(context).size.height * 0.9;

    OutlineInputBorder border([BorderSide side = BorderSide.none]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: side,
        );

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _SheetHandle(),
                const SizedBox(height: 18),
                _SheetHeader(
                  title: _isEditing ? 'Edit account' : 'Add account',
                  subtitle: _isEditing
                      ? 'Update this account\'s details'
                      : 'Set up a bank, wallet, or cash account',
                ),
                const SizedBox(height: 24),
                const _FieldLabel(label: 'Account name'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _nameController,
                  autofocus: !_isEditing,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    hintText: 'e.g. Nabil Bank',
                    prefixIcon: const Icon(Icons.account_balance_outlined),
                    filled: true,
                    fillColor: scheme.surfaceContainerHigh,
                    contentPadding: const EdgeInsets.symmetric(vertical: 18),
                    border: border(),
                    enabledBorder: border(),
                    focusedBorder: border(
                      BorderSide(color: scheme.primary, width: 2),
                    ),
                    errorBorder: border(
                      BorderSide(color: scheme.error, width: 1.5),
                    ),
                    focusedErrorBorder: border(
                      BorderSide(color: scheme.error, width: 2),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Enter an account name';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 22),
                const _FieldLabel(label: 'Account type'),
                const SizedBox(height: 8),
                _TypeSelector(
                  value: _type,
                  onChanged: (value) => setState(() => _type = value),
                ),
                const SizedBox(height: 22),
                const _FieldLabel(label: 'App icon', subtitle: 'Optional'),
                const SizedBox(height: 8),
                _AppPickerTile(
                  app: _selectedApp,
                  uninstalledPackageName: _selectedApp == null
                      ? _packageFromLogoPath(_logoPath)
                      : null,
                  onTap: () async {
                    final app = await widget.onPickApp();
                    if (app != null && mounted) {
                      setState(() {
                        _selectedApp = app;
                        _logoPath = '$_appLogoPrefix${app.packageName}';
                      });
                    }
                  },
                ),
                if (widget.isLoadingApps) ...[
                  const SizedBox(height: 14),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      minHeight: 4,
                      color: scheme.primary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Loading installed apps…',
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _submit,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(56),
                    ),
                    child: Text(
                      _isEditing ? 'Save changes' : 'Create account',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
                SizedBox(height: MediaQuery.of(context).padding.bottom + 8),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    Navigator.of(context).pop(
      _AccountFormData(
        name: _nameController.text.trim(),
        type: _type,
        logoPath: _logoPath,
      ),
    );
  }
}

class _AppPickerSheet extends StatefulWidget {
  final List<AppInfo> installedApps;

  const _AppPickerSheet({required this.installedApps});

  @override
  State<_AppPickerSheet> createState() => _AppPickerSheetState();
}

class _AppPickerSheetState extends State<_AppPickerSheet> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final query = _searchController.text.trim().toLowerCase();
    final filteredApps = widget.installedApps.where((app) {
      return app.name.toLowerCase().contains(query) ||
          app.packageName.toLowerCase().contains(query);
    }).toList();

    final maxHeight = MediaQuery.of(context).size.height * 0.8;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          const _SheetHandle(),
          const SizedBox(height: 18),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: _SheetHeader(title: 'Choose app icon', showClose: true),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: _PillSearchField(
              controller: _searchController,
              hint: 'Search installed apps',
              onChanged: (_) => setState(() {}),
              onClear: () {
                _searchController.clear();
                setState(() {});
              },
            ),
          ),
          const SizedBox(height: 14),
          Flexible(
            child: filteredApps.isEmpty
                ? Padding(
              padding: const EdgeInsets.all(32),
              child: Text(
                'No matching apps.',
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
            )
                : ListView.builder(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: filteredApps.length,
              itemBuilder: (context, index) {
                final app = filteredApps[index];
                final radius = _groupRadius(index, filteredApps.length);

                return Padding(
                  padding: EdgeInsets.only(
                    bottom: index == filteredApps.length - 1 ? 0 : 3,
                  ),
                  child: Material(
                    color: scheme.surfaceContainerHigh,
                    shape: RoundedRectangleBorder(borderRadius: radius),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => Navigator.of(context).pop(app),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            InstalledAppIcon(
                              packageName: app.packageName,
                              size: 44,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    app.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleSmall
                                        ?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    app.packageName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodySmall
                                        ?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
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
          SizedBox(height: MediaQuery.of(context).padding.bottom + 12),
        ],
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String label;
  final String? subtitle;

  const _FieldLabel({required this.label, this.subtitle});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final m3e = M3ETheme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: [
          Text(
            label,
            style: m3e.typography.emphasized.titleSmall.copyWith(
              color: scheme.primary,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(width: 6),
            Text(
              subtitle!,
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
            ),
          ],
        ],
      ),
    );
  }
}

class _TypeSelector extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;

  const _TypeSelector({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    const options = [
      ('bank', 'Bank', Icons.account_balance_rounded),
      ('wallet', 'Wallet', Icons.account_balance_wallet_rounded),
      ('cash', 'Cash', Icons.payments_rounded),
    ];

    final radius = BorderRadius.circular(24);

    return Row(
      children: [
        for (int i = 0; i < options.length; i++) ...[
          if (i != 0) const SizedBox(width: 8),
          Expanded(
            child: Builder(
              builder: (context) {
                final option = options[i];
                final isSelected = value == option.$1;

                return Semantics(
                  button: true,
                  selected: isSelected,
                  label: option.$2,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? scheme.primaryContainer
                          : scheme.surfaceContainerHigh,
                      borderRadius: radius,
                    ),
                    child: Material(
                      type: MaterialType.transparency,
                      child: InkWell(
                        onTap: () => onChanged(option.$1),
                        borderRadius: radius,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: Column(
                            children: [
                              _ScallopBadge(
                                icon: isSelected
                                    ? Icons.check_rounded
                                    : option.$3,
                                accent: scheme.primary,
                                onAccent: scheme.onPrimary,
                                solid: isSelected,
                                size: 44,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                option.$2,
                                style: theme.textTheme.labelLarge?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: isSelected
                                      ? scheme.onPrimaryContainer
                                      : scheme.onSurface,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}

class _AppPickerTile extends StatelessWidget {
  final AppInfo? app;

  /// Package name of an account's saved app when it is no longer installed,
  /// so the edit form can still show which app the account was linked to.
  final String? uninstalledPackageName;

  final VoidCallback onTap;

  const _AppPickerTile({
    required this.app,
    this.uninstalledPackageName,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Material(
      color: scheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              InstalledAppIcon(packageName: app?.packageName ?? '', size: 44),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      app?.name ?? (uninstalledPackageName ?? 'Choose app'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      app?.packageName ??
                          (uninstalledPackageName != null
                              ? 'App not installed'
                              : 'No app selected'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.arrow_forward_rounded,
                size: 20,
                color: scheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}