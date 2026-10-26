import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/database/services/backup_service.dart';
import '../../providers/database_provider.dart';
import '../../app/app_restart.dart';
import 'widgets/expressive_bits.dart';

class BackupActions {
  BackupActions._();

  static const List<String> _searchFolders = [
    '/storage/emulated/0/Download',
    '/storage/emulated/0/Documents',
  ];

  static Future<void> exportBackup(BuildContext context, WidgetRef ref) async {
    try {
      _showMessage(context, 'Preparing backup\u2026');

      final db = ref.read(databaseProvider);
      final service = BackupService(db);
      final jsonString = await service.exportJson();

      if (!context.mounted) return;

      final timestamp = DateTime.now()
          .toIso8601String()
          .replaceAll(':', '-')
          .replaceAll('.', '-');

      final savedPath = await FilePicker.saveFile(
        dialogTitle: 'Save Artha backup',
        fileName: 'artha_backup_$timestamp.json',
        type: FileType.custom,
        allowedExtensions: ['json'],
        bytes: utf8.encode(jsonString),
      );

      if (!context.mounted) return;

      if (savedPath == null) {
        _showMessage(context, 'Backup export cancelled.');
        return;
      }

      _showMessage(context, 'Backup saved successfully.');
    } catch (error) {
      if (!context.mounted) return;
      _showMessage(context, 'Could not export backup: $error', isError: true);
    }
  }

  static Future<void> importBackup(BuildContext context, WidgetRef ref) async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      showDragHandle: false,
      builder: (_) => const _ImportSourceSheet(),
    );

    if (choice == null || !context.mounted) return;

    try {
      final String? jsonString = switch (choice) {
        'storage' => await _readBackupFromStorage(context),
        _ => await _readBackupFromClipboard(),
      };

      if (jsonString == null || !context.mounted) return;

      await _restoreFromJson(context, ref, jsonString);
    } on FormatException catch (error) {
      if (!context.mounted) return;
      _showMessage(context, error.message, isError: true);
    } catch (error) {
      if (!context.mounted) return;
      _showMessage(context, 'Could not import backup: $error', isError: true);
    }
  }

  static Future<String?> _readBackupFromStorage(BuildContext context) async {
    var status = await Permission.manageExternalStorage.status;

    if (!status.isGranted) {
      status = await Permission.manageExternalStorage.request();
    }

    if (!status.isGranted) {
      throw const FormatException(
        'All files access was not granted. Enable it for Artha in '
            'Settings, then try again.',
      );
    }

    final files = <File>[];

    for (final folder in _searchFolders) {
      final dir = Directory(folder);
      if (!await dir.exists()) continue;

      await for (final entity in dir.list(followLinks: false)) {
        if (entity is File && entity.path.toLowerCase().endsWith('.json')) {
          files.add(entity);
        }
      }
    }

    if (files.isEmpty) {
      throw const FormatException(
        'No .json files found in Download or Documents.',
      );
    }

    files.sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));

    if (!context.mounted) return null;

    final selected = await showModalBottomSheet<File>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      showDragHandle: false,
      builder: (_) => _FilePickerSheet(files: files),
    );

    if (selected == null) return null;

    return selected.readAsString();
  }

  static Future<String?> _readBackupFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim() ?? '';

    if (text.isEmpty) {
      throw const FormatException(
        'The clipboard is empty. Copy the backup text first.',
      );
    }

    return text;
  }

  static Future<void> _restoreFromJson(
      BuildContext context,
      WidgetRef ref,
      String jsonString,
      ) async {
    final db = ref.read(databaseProvider);
    final service = BackupService(db);

    final backup = service.validateJson(jsonString);
    final data = backup['data'] as Map<String, dynamic>;

    final categories = (data['categories'] as List).length;
    final transactions = (data['transactions'] as List).length;
    final sources = (data['financialSources'] as List).length;
    final budgets = (data['budgets'] as List).length;
    final loans = (data['loans'] as List).length;
    final payments = (data['loanPayments'] as List).length;
    final settings = (data['appSettings'] as List).length;
    // Optional: backups made before subscriptions existed don't have them.
    final subscriptions = (data['subscriptions'] as List?)?.length ?? 0;
    final subscriptionPayments =
        (data['subscriptionPayments'] as List?)?.length ?? 0;

    final totalRecords =
        categories +
            transactions +
            sources +
            budgets +
            loans +
            payments +
            subscriptions +
            subscriptionPayments +
            settings;

    if (!context.mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _RestoreConfirmDialog(
        categories: categories,
        transactions: transactions,
        sources: sources,
        budgets: budgets,
        loans: loans,
        payments: payments,
        subscriptions: subscriptions,
        subscriptionPayments: subscriptionPayments,
        settings: settings,
        totalRecords: totalRecords,
      ),
    );

    if (confirmed != true || !context.mounted) return;

    _showMessage(context, 'Restoring backup\u2026');

    await service.restoreJson(jsonString);

    if (!context.mounted) return;

    await _showRestoreSuccessDialog(context, totalRecords);

    if (!context.mounted) return;

    AppRestart.restart(context);
  }

  static Future<void> _showRestoreSuccessDialog(
      BuildContext context,
      int totalRecords,
      ) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        final scheme = theme.colorScheme;
        final m3e = M3ETheme.of(dialogContext);

        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(32),
          ),
          backgroundColor: scheme.surface,
          surfaceTintColor: scheme.surfaceTint,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: ScallopBadge(
                    icon: Icons.check_rounded,
                    accent: scheme.primary,
                    size: 72,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Backup restored',
                  textAlign: TextAlign.center,
                  style: m3e.typography.emphasized.titleLarge.copyWith(
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '$totalRecords records were restored successfully.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text(
                      'OK',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  static void _showMessage(
      BuildContext context,
      String message, {
        bool isError = false,
      }) {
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

// ─────────────────────────────────────────────────────────────────────────
// Grouped radius (same helper as every other grouped list)
// ─────────────────────────────────────────────────────────────────────────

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

// ─────────────────────────────────────────────────────────────────────────
// Import source sheet
// ─────────────────────────────────────────────────────────────────────────

class _ImportSourceSheet extends StatelessWidget {
  const _ImportSourceSheet();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final m3e = M3ETheme.of(context);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SheetHandle(),
            const SizedBox(height: 18),
            Row(
              children: [
                ScallopBadge(
                  icon: Icons.restore_rounded,
                  accent: scheme.primary,
                  size: 44,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Import backup',
                        style: m3e.typography.emphasized.titleLarge.copyWith(
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Choose where your backup file is',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            _SourceOption(
              icon: Icons.sd_storage_rounded,
              title: 'Browse storage',
              subtitle: 'Lists .json files from Download and Documents',
              borderRadius: _groupRadius(0, 2),
              onTap: () => Navigator.of(context).pop('storage'),
            ),
            const SizedBox(height: 3),
            _SourceOption(
              icon: Icons.content_paste_rounded,
              title: 'Paste from clipboard',
              subtitle: 'Copy the backup text first, then paste it',
              borderRadius: _groupRadius(1, 2),
              onTap: () => Navigator.of(context).pop('clipboard'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SourceOption extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final BorderRadius borderRadius;
  final VoidCallback onTap;

  const _SourceOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.borderRadius,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Material(
      color: scheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(borderRadius: borderRadius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              ScallopBadge(
                icon: icon,
                accent: scheme.primary,
                size: 46,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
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

// ─────────────────────────────────────────────────────────────────────────
// File picker (converted from Dialog to bottom sheet)
// ─────────────────────────────────────────────────────────────────────────

class _FilePickerSheet extends StatelessWidget {
  final List<File> files;

  const _FilePickerSheet({required this.files});

  String _fileName(String path) => path.split('/').last;

  String _formattedDate(File file) {
    try {
      final dt = file.lastModifiedSync();
      final d = dt.day.toString().padLeft(2, '0');
      final m = dt.month.toString().padLeft(2, '0');
      final h = dt.hour.toString().padLeft(2, '0');
      final min = dt.minute.toString().padLeft(2, '0');
      return '$d/$m/${dt.year}  ·  $h:$min';
    } catch (_) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final m3e = M3ETheme.of(context);

    final media = MediaQuery.of(context);
    final maxHeight = media.size.height * 0.75;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SheetHandle(),
              const SizedBox(height: 18),
              Row(
                children: [
                  ScallopBadge(
                    icon: Icons.folder_open_rounded,
                    accent: scheme.primary,
                    size: 44,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Select backup',
                          style:
                          m3e.typography.emphasized.titleLarge.copyWith(
                            color: scheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${files.length} file${files.length == 1 ? '' : 's'} '
                              'found',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Flexible(
                child: ListView(
                  padding: EdgeInsets.zero,
                  shrinkWrap: true,
                  children: [
                    for (int i = 0; i < files.length; i++) ...[
                      _FileRow(
                        file: files[i],
                        fileName: _fileName(files[i].path),
                        subtitle: _formattedDate(files[i]),
                        borderRadius: _groupRadius(i, files.length),
                        onTap: () =>
                            Navigator.of(context).pop(files[i]),
                      ),
                      if (i != files.length - 1) const SizedBox(height: 3),
                    ],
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

class _FileRow extends StatelessWidget {
  final File file;
  final String fileName;
  final String subtitle;
  final BorderRadius borderRadius;
  final VoidCallback onTap;

  const _FileRow({
    required this.file,
    required this.fileName,
    required this.subtitle,
    required this.borderRadius,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Material(
      color: scheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(borderRadius: borderRadius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              ScallopBadge(
                icon: Icons.description_outlined,
                accent: scheme.primary,
                size: 46,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      fileName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.chevron_right_rounded,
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

// ─────────────────────────────────────────────────────────────────────────
// Restore confirmation dialog
// ─────────────────────────────────────────────────────────────────────────

class _RestoreConfirmDialog extends StatelessWidget {
  final int categories;
  final int transactions;
  final int sources;
  final int budgets;
  final int loans;
  final int payments;
  final int subscriptions;
  final int subscriptionPayments;
  final int settings;
  final int totalRecords;

  const _RestoreConfirmDialog({
    required this.categories,
    required this.transactions,
    required this.sources,
    required this.budgets,
    required this.loans,
    required this.payments,
    required this.subscriptions,
    required this.subscriptionPayments,
    required this.settings,
    required this.totalRecords,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final m3e = M3ETheme.of(context);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
      backgroundColor: scheme.surface,
      surfaceTintColor: scheme.surfaceTint,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: ScallopBadge(
                  icon: Icons.warning_amber_rounded,
                  accent: scheme.error,
                  size: 72,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Restore backup?',
                textAlign: TextAlign.center,
                style: m3e.typography.emphasized.titleLarge.copyWith(
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'This will replace your current Artha database with the '
                    'contents of the selected backup.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  children: [
                    _CountRow(
                      icon: Icons.category_outlined,
                      label: 'Categories',
                      count: categories,
                    ),
                    _CountRow(
                      icon: Icons.receipt_long_outlined,
                      label: 'Transactions',
                      count: transactions,
                    ),
                    _CountRow(
                      icon: Icons.account_balance_wallet_outlined,
                      label: 'Financial sources',
                      count: sources,
                    ),
                    _CountRow(
                      icon: Icons.savings_outlined,
                      label: 'Budgets',
                      count: budgets,
                    ),
                    _CountRow(
                      icon: Icons.handshake_outlined,
                      label: 'Loans',
                      count: loans,
                    ),
                    _CountRow(
                      icon: Icons.payments_outlined,
                      label: 'Loan payments',
                      count: payments,
                    ),
                    _CountRow(
                      icon: Icons.subscriptions_outlined,
                      label: 'Subscriptions',
                      count: subscriptions,
                    ),
                    _CountRow(
                      icon: Icons.autorenew_rounded,
                      label: 'Subscription payments',
                      count: subscriptionPayments,
                    ),
                    _CountRow(
                      icon: Icons.settings_outlined,
                      label: 'App settings',
                      count: settings,
                      isLast: true,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: scheme.errorContainer.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 18,
                      color: scheme.error,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '$totalRecords records will be restored. Export first '
                            'if you want a copy.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          height: 1.4,
                          fontWeight: FontWeight.w500,
                          color: scheme.onErrorContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Text(
                        'Cancel',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      style: FilledButton.styleFrom(
                        backgroundColor: scheme.error,
                        foregroundColor: scheme.onError,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Text(
                        'Restore',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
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
}

class _CountRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final int count;
  final bool isLast;

  const _CountRow({
    required this.icon,
    required this.label,
    required this.count,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 10),
      child: Row(
        children: [
          Icon(icon, size: 18, color: scheme.onSurfaceVariant),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          Text(
            '$count',
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: scheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}