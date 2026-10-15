import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:installed_apps/installed_apps.dart';

import '../../../core/database/app_database.dart';
import '../../../core/theme/app_theme.dart';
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
          _assignments[provider.id] =
              provider.financialSourceId ?? _unassigned;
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

      apps.sort(
            (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      );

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

    final financialSourceId =
    selectedSourceId == _unassigned ? null : selectedSourceId;

    try {
      await ref.read(smsProviderDaoProvider).assignFinancialSource(
        providerId: providerId,
        financialSourceId: financialSourceId,
      );

      // Link transactions that were imported before this sender was mapped so
      // the change shows up immediately instead of after the next sync.
      final relinked =
      await ref.read(transactionDaoProvider).linkSmsTransactionsForSender(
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

    final availableSources =
    _financialSources.where((s) => s.isActive == true).toList();

    final selected = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: _sheetColor(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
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
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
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

      final sourceId = await ref.read(financialSourceDaoProvider).insertSource(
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
        await ref.read(transactionDaoProvider).linkNotificationTransactionsForPackage(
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
        await ref.read(transactionDaoProvider).linkNotificationTransactionsForPackage(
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
        icon: Icon(
          Icons.delete_outline_rounded,
          size: 30,
          color: scheme.error,
        ),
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
        _snack(context, 'Could not load installed apps. Try refreshing.',
            isError: true);
      }
      return null;
    }

    final selected = await showModalBottomSheet<AppInfo>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: _sheetColor(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _AppPickerSheet(
        installedApps: _installedApps,
      ),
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
        borderRadius: BorderRadius.circular(14),
        fallback: _typedAccountIcon(source.type as String, size: size),
      );
    }

    return _typedAccountIcon(source.type as String, size: size);
  }

  Widget _typedAccountIcon(String type, {required double size}) {
    final scheme = Theme.of(context).colorScheme;

    final icon = switch (type) {
      'bank' => Icons.account_balance_rounded,
      'wallet' => Icons.account_balance_wallet_rounded,
      'cash' => Icons.payments_rounded,
      _ => Icons.account_balance_outlined,
    };

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: scheme.primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(icon, color: scheme.primary),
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

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? scheme.surface : AppColors.neutral;

    return Scaffold(
      backgroundColor: surface,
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
        backgroundColor: scheme.primary,
        foregroundColor: Colors.white,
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
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_isLoading) {
      return Center(
        child: CircularProgressIndicator(color: scheme.primary),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline_rounded,
                  size: 44, color: scheme.error),
              const SizedBox(height: 12),
              Text(
                'Could not load accounts',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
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

    return RefreshIndicator(
      color: scheme.primary,
      onRefresh: _loadData,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(20, 8, 20, 100 + bottomInset),
        children: [
          if (_financialSources.isEmpty)
            _buildNoAccountsState(context)
          else ...[
            _SectionLabel(
              label: 'Your accounts',
              count: _financialSources.length,
              scheme: scheme,
            ),
            const SizedBox(height: 10),
            ..._financialSources.map(
                  (source) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _buildAccountCard(context, source, isDark),
              ),
            ),
          ],
          const SizedBox(height: 28),
          _SectionLabel(
            label: 'SMS sender mapping',
            count: _providers.length,
            scheme: scheme,
          ),
          const SizedBox(height: 6),
          Text(
            'Link each SMS sender to the account where its transactions belong.',
            style: TextStyle(
              fontSize: 13,
              height: 1.45,
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 14),
          if (_providers.isEmpty)
            _buildEmptyProvidersState(context)
          else
            _buildLinkSenderPrompt(context, isDark: isDark),
        ],
      ),
    );
  }

  Widget _buildAccountCard(
      BuildContext context,
      dynamic source,
      bool isDark,
      ) {
    final scheme = Theme.of(context).colorScheme;
    final account = source as FinancialSource;

    return Material(
      color: isDark ? scheme.surfaceContainerHigh : Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _showAccountSheet(existing: account),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            boxShadow: isDark
                ? null
                : [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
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
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _accountTypeLabel(account.type),
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<_AccountAction>(
                tooltip: 'Account options',
                icon: Icon(
                  Icons.more_vert_rounded,
                  color: scheme.onSurfaceVariant,
                  size: 20,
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
                        Text(
                          'Delete',
                          style: TextStyle(color: scheme.error),
                        ),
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

  Widget _buildProviderCard(
      BuildContext context, {
        required dynamic provider,
        required bool isDark,
      }) {
    final scheme = Theme.of(context).colorScheme;

    final providerId = provider.id as int;
    final selectedSourceId = _assignments[providerId] ?? _unassigned;
    final isSaving = _savingProviderIds.contains(providerId);

    dynamic linkedSource;
    if (selectedSourceId != _unassigned) {
      for (final s in _financialSources) {
        if (s.id == selectedSourceId) {
          linkedSource = s;
          break;
        }
      }
    }

    return Material(
      color: isDark ? scheme.surfaceContainerHigh : Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: isSaving ? null : () => _showLinkSheet(provider),
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            boxShadow: isDark
                ? null
                : [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: scheme.primary.withValues(
                        alpha: isDark ? 0.20 : 0.10,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.sms_outlined,
                      color: scheme.primary,
                      size: 21,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          provider.displayName as String,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          provider.senderId as String,
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isSaving)
                    SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: scheme.primary,
                      ),
                    )
                  else
                    Icon(
                      Icons.chevron_right_rounded,
                      color: scheme.onSurfaceVariant,
                      size: 20,
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: linkedSource != null
                      ? scheme.primary.withValues(
                    alpha: isDark ? 0.15 : 0.08,
                  )
                      : (isDark
                      ? Colors.white.withValues(alpha: 0.05)
                      : const Color(0xFFF1F5F9)),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      linkedSource != null
                          ? Icons.check_circle_rounded
                          : Icons.link_off_rounded,
                      size: 16,
                      color: linkedSource != null
                          ? scheme.primary
                          : scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        linkedSource != null
                            ? 'Linked to ${linkedSource.name}'
                            : 'Not linked to any account',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: linkedSource != null
                              ? scheme.primary
                              : scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    Text(
                      'Change',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: scheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNoAccountsState(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
      decoration: BoxDecoration(
        color: isDark ? scheme.surfaceContainerHigh : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: isDark
            ? null
            : [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.account_balance_wallet_outlined,
              color: scheme.primary,
              size: 26,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'No accounts yet',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Create your first bank, wallet, or cash account.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: () => _showAccountSheet(),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Create account'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyProvidersState(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? scheme.surfaceContainerHigh : Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.mark_email_unread_outlined,
            color: scheme.onSurfaceVariant,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'No SMS senders discovered yet. Run SMS inbox sync, then refresh this page.',
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLinkSenderPrompt(BuildContext context, {required bool isDark}) {
    final scheme = Theme.of(context).colorScheme;

    return Material(
      color: isDark ? scheme.surfaceContainerHigh : Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: () => _showAllSendersSheet(context),
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: scheme.outlineVariant.withValues(alpha: 0.4),
              width: 1,
            ),
            boxShadow: isDark
                ? null
                : [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: isDark ? 0.20 : 0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.link_rounded,
                  color: scheme.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Link a sender',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${_providers.length} sender(s) discovered · tap to map',
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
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
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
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
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? scheme.surfaceContainerHigh : Colors.white;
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
          backgroundColor:
          isError ? scheme.errorContainer : scheme.primaryContainer,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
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

class _SectionLabel extends StatelessWidget {
  final String label;
  final int count;
  final ColorScheme scheme;

  const _SectionLabel({
    required this.label,
    required this.count,
    required this.scheme,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            color: scheme.onSurface,
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: scheme.primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(100),
          ),
          child: Text(
            '$count',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: scheme.primary,
            ),
          ),
        ),
      ],
    );
  }
}

class _SheetHandle extends StatelessWidget {
  final ColorScheme scheme;
  final bool isDark;

  const _SheetHandle({required this.scheme, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 40,
        height: 4,
        decoration: BoxDecoration(
          color: isDark
              ? scheme.outlineVariant.withValues(alpha: 0.6)
              : const Color(0xFFE2E8F0),
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}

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
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final media = MediaQuery.of(context);
    final bottomInset = media.viewInsets.bottom;
    final maxHeight = (media.size.height * 0.7 - bottomInset).clamp(
      200.0,
      media.size.height,
    );

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
          const SizedBox(height: 12),
          _SheetHandle(scheme: scheme, isDark: isDark),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Link SMS senders',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${_filteredProviders.length} of ${widget.providers.length} senders',
                        style: TextStyle(
                          fontSize: 13,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              style: TextStyle(color: scheme.onSurface),
              decoration: InputDecoration(
                hintText: 'Search by sender name or ID',
                hintStyle: TextStyle(color: scheme.onSurfaceVariant),
                prefixIcon: Icon(
                  Icons.search_rounded,
                  color: scheme.onSurfaceVariant,
                ),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () {
                        _searchController.clear();
                        setState(() {});
                      },
                    )
                    : null,
                filled: true,
                fillColor: isDark
                    ? const Color(0xFF1A1A1A)
                    : const Color(0xFFF8FAFC),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(
                    color: scheme.outlineVariant.withValues(alpha: 0.4),
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(
                    color: scheme.outlineVariant.withValues(alpha: 0.4),
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(
                    color: scheme.primary,
                    width: 1.5,
                  ),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 13,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Flexible(
            child: _filteredProviders.isEmpty
                ? _buildEmptySearchState(scheme, isDark)
                : ListView.builder(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: _filteredProviders.length,
              itemBuilder: (context, index) {
                final provider = _filteredProviders[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _AllSenderCard(
                    provider: provider,
                    selectedSourceId: widget.assignments[provider.id as int] ?? widget.unassignedValue,
                    financialSources: widget.financialSources,
                    savingProviderIds: widget.savingProviderIds,
                    unassignedValue: widget.unassignedValue,
                    scheme: scheme,
                    isDark: isDark,
                    onTap: () => widget.onLink(provider),
                  ),
                );
              },
            ),
          ),
          SizedBox(height: MediaQuery.of(context).padding.bottom + 8),
        ],
      ),
      ),
    );
  }

  Widget _buildEmptySearchState(ColorScheme scheme, bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: scheme.outlineVariant.withValues(alpha: 0.25),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.search_off_rounded,
              color: scheme.onSurfaceVariant,
              size: 24,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            _searchController.text.isNotEmpty
                ? 'No matching senders'
                : 'No senders discovered yet',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _searchController.text.isNotEmpty
                ? 'Try a different search term.'
                : 'Run SMS inbox sync to discover senders.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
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
  final ColorScheme scheme;
  final bool isDark;
  final VoidCallback onTap;

  const _AllSenderCard({
    required this.provider,
    required this.selectedSourceId,
    required this.financialSources,
    required this.savingProviderIds,
    required this.unassignedValue,
    required this.scheme,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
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

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: isSaving ? null : onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1A1A1A) : Colors.white,
                borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isDark
                  ? scheme.outlineVariant.withValues(alpha: 0.5)
                  : scheme.outlineVariant.withValues(alpha: 0.25),
              width: 1,
            ),
            boxShadow: isDark
                ? null
                : [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 12,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: scheme.primary.withValues(
                        alpha: isDark ? 0.25 : 0.10,
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      Icons.sms_outlined,
                      color: scheme.primary,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          provider.displayName as String,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          provider.senderId as String,
                          style: TextStyle(
                            fontSize: 13,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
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
                      Icons.chevron_right_rounded,
                      color: scheme.onSurfaceVariant,
                      size: 22,
                    ),
                ],
              ),
              const SizedBox(height: 14),
              _SenderMetaRow(
                linkedSource: linkedSource,
                scheme: scheme,
                isDark: isDark,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SenderMetaRow extends StatelessWidget {
  final dynamic linkedSource;
  final ColorScheme scheme;
  final bool isDark;

  const _SenderMetaRow({
    required this.linkedSource,
    required this.scheme,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final isLinked = linkedSource != null;

    return Row(
      children: [
        Icon(
          isLinked ? Icons.link_rounded : Icons.link_off_rounded,
          size: 14,
          color: isLinked ? scheme.primary : scheme.onSurfaceVariant,
        ),
        const SizedBox(width: 6),
        Text(
          isLinked
              ? 'Linked to ${linkedSource.name as String}'
              : 'Not linked to any account',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: isLinked ? scheme.primary : scheme.onSurfaceVariant,
          ),
        ),
      ],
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
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SheetHandle(scheme: scheme, isDark: isDark),
            const SizedBox(height: 20),
            Text(
              'Link SMS sender',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '$providerName · $senderId',
              style: TextStyle(
                fontSize: 12,
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            _LinkOption(
              title: 'Not assigned',
              subtitle: 'Leave this sender unlinked',
              icon: Icons.link_off_rounded,
              isSelected: selectedSourceId == unassignedValue,
              onTap: () => onSelect(unassignedValue),
              scheme: scheme,
              isDark: isDark,
            ),
            const SizedBox(height: 8),
            ...sources.map(
                  (source) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _LinkOption(
                  title: source.name as String,
                  subtitle: _typeLabel(source.type as String),
                  icon: _typeIcon(source.type as String),
                  isSelected: selectedSourceId == source.id,
                  onTap: () => onSelect(source.id as int),
                  scheme: scheme,
                  isDark: isDark,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _typeLabel(String type) => switch (type) {
    'bank' => 'Bank account',
    'wallet' => 'Digital wallet',
    'cash' => 'Cash',
    _ => type,
  };

  static IconData _typeIcon(String type) => switch (type) {
    'bank' => Icons.account_balance_rounded,
    'wallet' => Icons.account_balance_wallet_rounded,
    'cash' => Icons.payments_rounded,
    _ => Icons.account_balance_outlined,
  };
}

class _LinkOption extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;
  final ColorScheme scheme;
  final bool isDark;

  const _LinkOption({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.isSelected,
    required this.onTap,
    required this.scheme,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected
          ? scheme.primary.withValues(alpha: isDark ? 0.15 : 0.08)
          : Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected
                  ? scheme.primary.withValues(alpha: 0.5)
                  : scheme.outlineVariant.withValues(alpha: 0.3),
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isSelected
                      ? scheme.primary.withValues(
                    alpha: isDark ? 0.20 : 0.12,
                  )
                      : (isDark
                      ? Colors.white.withValues(alpha: 0.05)
                      : const Color(0xFFF1F5F9)),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  icon,
                  size: 20,
                  color:
                  isSelected ? scheme.primary : scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (isSelected)
                Icon(
                  Icons.check_circle_rounded,
                  color: scheme.primary,
                  size: 22,
                ),
            ],
          ),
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
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final maxHeight = MediaQuery.of(context).size.height * 0.9;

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
                _SheetHandle(scheme: scheme, isDark: isDark),
                const SizedBox(height: 20),
                Text(
                  _isEditing ? 'Edit account' : 'Add account',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _isEditing
                      ? 'Update this account\'s details'
                      : 'Set up a bank, wallet, or cash account',
                  style: TextStyle(
                    fontSize: 13,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 24),
                _FieldLabel(label: 'Account name', scheme: scheme),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _nameController,
                  autofocus: !_isEditing,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    hintText: 'e.g. Nabil Bank',
                    prefixIcon: const Icon(Icons.account_balance_outlined),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Enter an account name';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                _FieldLabel(label: 'Account type', scheme: scheme),
                const SizedBox(height: 8),
                _TypeSelector(
                  value: _type,
                  onChanged: (value) => setState(() => _type = value),
                  scheme: scheme,
                  isDark: isDark,
                ),
                const SizedBox(height: 20),
                _FieldLabel(
                  label: 'App icon',
                  subtitle: 'Optional',
                  scheme: scheme,
                ),
                const SizedBox(height: 8),
                _AppPickerTile(
                  app: _selectedApp,
                  uninstalledPackageName: _selectedApp == null
                      ? _packageFromLogoPath(_logoPath)
                      : null,
                  scheme: scheme,
                  isDark: isDark,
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
                      backgroundColor: scheme.primary,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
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
                SizedBox(
                  height: MediaQuery.of(context).padding.bottom + 8,
                ),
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

  const _AppPickerSheet({
    required this.installedApps,
  });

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
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final query = _searchController.text.trim().toLowerCase();
    final filteredApps = widget.installedApps.where((app) {
      return app.name.toLowerCase().contains(query) ||
          app.packageName.toLowerCase().contains(query);
    }).toList();

    final maxHeight = MediaQuery.of(context).size.height * 0.75;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          _SheetHandle(scheme: scheme, isDark: isDark),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Choose app icon',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search installed apps',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                  onPressed: () {
                    _searchController.clear();
                    setState(() {});
                  },
                  icon: const Icon(Icons.close_rounded),
                ),
                border: const OutlineInputBorder(),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Flexible(
            child: filteredApps.isEmpty
                ? Center(
              child: Text(
                'No matching apps.',
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
            )
                : ListView.builder(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              itemCount: filteredApps.length,
              itemBuilder: (context, index) {
                final app = filteredApps[index];
                return ListTile(
                  leading: InstalledAppIcon(
                    packageName: app.packageName,
                    size: 40,
                  ),
                  title: Text(
                    app.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    app.packageName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  onTap: () => Navigator.of(context).pop(app),
                );
              },
            ),
          ),
          SizedBox(height: MediaQuery.of(context).padding.bottom + 8),
        ],
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String label;
  final String? subtitle;
  final ColorScheme scheme;

  const _FieldLabel({
    required this.label,
    this.subtitle,
    required this.scheme,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: scheme.onSurface,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(width: 6),
          Text(
            subtitle!,
            style: TextStyle(
              fontSize: 12,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}

class _TypeSelector extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;
  final ColorScheme scheme;
  final bool isDark;

  const _TypeSelector({
    required this.value,
    required this.onChanged,
    required this.scheme,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    const options = [
      ('bank', 'Bank', Icons.account_balance_rounded),
      ('wallet', 'Wallet', Icons.account_balance_wallet_rounded),
      ('cash', 'Cash', Icons.payments_rounded),
    ];

    return Row(
      children: options.map((option) {
        final isSelected = value == option.$1;

        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(
              right: option.$1 == 'cash' ? 0 : 8,
            ),
            child: Material(
              color: isSelected
                  ? scheme.primary.withValues(alpha: isDark ? 0.15 : 0.08)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                onTap: () => onChanged(option.$1),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isSelected
                          ? scheme.primary.withValues(alpha: 0.5)
                          : scheme.outlineVariant.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        option.$3,
                        size: 22,
                        color: isSelected
                            ? scheme.primary
                            : scheme.onSurfaceVariant,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        option.$2,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: isSelected
                              ? scheme.primary
                              : scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _AppPickerTile extends StatelessWidget {
  final AppInfo? app;

  /// Package name of an account's saved app when it is no longer installed,
  /// so the edit form can still show which app the account was linked to.
  final String? uninstalledPackageName;

  final ColorScheme scheme;
  final bool isDark;
  final VoidCallback onTap;

  const _AppPickerTile({
    required this.app,
    this.uninstalledPackageName,
    required this.scheme,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isDark
                  ? scheme.outlineVariant.withValues(alpha: 0.4)
                  : const Color(0xFFE2E8F0),
            ),
          ),
          child: Row(
            children: [
              InstalledAppIcon(packageName: app?.packageName ?? '', size: 42),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      app?.name ??
                          (uninstalledPackageName ?? 'Choose app'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurface,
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
                      style: TextStyle(
                        fontSize: 12,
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
    );
  }
}
