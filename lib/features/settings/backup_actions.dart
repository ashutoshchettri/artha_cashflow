import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../core/database/services/backup_service.dart';
import '../../providers/database_provider.dart';
import '../../app/app_restart.dart';

class BackupActions {
  BackupActions._();

  static const List<String> _searchFolders = [
    '/storage/emulated/0/Download',
    '/storage/emulated/0/Documents',
  ];

  static Future<void> exportBackup(
      BuildContext context,
      WidgetRef ref,
      ) async {
    try {
      _showMessage(context, 'Preparing backup...');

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

      _showMessage(
        context,
        'Could not export backup: $error',
        isError: true,
      );
    }
  }

  static Future<void> importBackup(
      BuildContext context,
      WidgetRef ref,
      ) async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) => _ImportSourceSheet(),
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

      _showMessage(
        context,
        'Could not import backup: $error',
        isError: true,
      );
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

    files.sort(
          (a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()),
    );

    if (!context.mounted) return null;

    final selected = await showDialog<File>(
      context: context,
      builder: (dialogContext) => _FilePickerDialog(files: files),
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

    final totalRecords = categories +
        transactions +
        sources +
        budgets +
        loans +
        payments +
        settings;

    if (!context.mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => _RestoreConfirmDialog(
        categories: categories,
        transactions: transactions,
        sources: sources,
        budgets: budgets,
        loans: loans,
        payments: payments,
        settings: settings,
        totalRecords: totalRecords,
      ),
    );

    // Abort if the user cancelled or dismissed the confirmation dialog.
    if (confirmed != true || !context.mounted) return;

    _showMessage(context, 'Restoring backup...');

    await service.restoreJson(jsonString);

    if (!context.mounted) return;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        final scheme = Theme.of(dialogContext).colorScheme;

        return AlertDialog(
          icon: Icon(
            Icons.check_circle_rounded,
            size: 32,
            color: scheme.primary,
          ),
          title: const Text(
            'Backup restored',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          content: Text(
            '$totalRecords records were restored successfully.',
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('OK'),
            ),
          ],
        );
      },
    );

    if (!context.mounted) return;

    AppRestart.restart(context);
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

class _ImportSourceSheet extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Import backup',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Choose where your backup file is located',
              style: TextStyle(
                fontSize: 13,
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            _SourceOption(
              icon: Icons.sd_storage_rounded,
              title: 'Browse storage',
              subtitle: 'Lists .json files from Download and Documents',
              onTap: () => Navigator.of(context).pop('storage'),
              scheme: scheme,
              isDark: isDark,
            ),
            const SizedBox(height: 10),
            _SourceOption(
              icon: Icons.content_paste_rounded,
              title: 'Paste from clipboard',
              subtitle: 'Copy the backup text first, then paste it',
              onTap: () => Navigator.of(context).pop('clipboard'),
              scheme: scheme,
              isDark: isDark,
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
  final VoidCallback onTap;
  final ColorScheme scheme;
  final bool isDark;

  const _SourceOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    required this.scheme,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final border = isDark
        ? scheme.outlineVariant.withValues(alpha: 0.4)
        : const Color(0xFFE2E8F0);

    return Material(
      color: isDark ? scheme.surfaceContainerHigh : Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: border),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: scheme.primary
                      .withValues(alpha: isDark ? 0.20 : 0.10),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: scheme.primary, size: 22),
              ),
              const SizedBox(width: 14),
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
                    const SizedBox(height: 3),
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
}

class _FilePickerDialog extends StatelessWidget {
  final List<File> files;

  const _FilePickerDialog({required this.files});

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
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 520),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Select backup',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                            color: scheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${files.length} file${files.length == 1 ? '' : 's'} found',
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                    tooltip: 'Close',
                  ),
                ],
              ),
            ),
            Divider(
              height: 1,
              color: isDark
                  ? scheme.outlineVariant.withValues(alpha: 0.4)
                  : const Color(0xFFE2E8F0),
            ),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: files.length,
                separatorBuilder: (_, _) => Divider(
                  height: 1,
                  indent: 72,
                  color: isDark
                      ? scheme.outlineVariant.withValues(alpha: 0.3)
                      : const Color(0xFFF1F5F9),
                ),
                itemBuilder: (context, index) {
                  final file = files[index];
                  return InkWell(
                    onTap: () => Navigator.of(context).pop(file),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: scheme.primary.withValues(
                                alpha: isDark ? 0.20 : 0.10,
                              ),
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: Icon(
                              Icons.description_outlined,
                              color: scheme.primary,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _fileName(file.path),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: scheme.onSurface,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  _formattedDate(file),
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _RestoreConfirmDialog extends StatelessWidget {
  final int categories;
  final int transactions;
  final int sources;
  final int budgets;
  final int loans;
  final int payments;
  final int settings;
  final int totalRecords;

  const _RestoreConfirmDialog({
    required this.categories,
    required this.transactions,
    required this.sources,
    required this.budgets,
    required this.loans,
    required this.payments,
    required this.settings,
    required this.totalRecords,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AlertDialog(
      icon: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: scheme.error.withValues(alpha: isDark ? 0.20 : 0.12),
          shape: BoxShape.circle,
        ),
        child: Icon(
          Icons.warning_amber_rounded,
          size: 28,
          color: scheme.error,
        ),
      ),
      title: const Text(
        'Restore backup?',
        textAlign: TextAlign.center,
        style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -0.3),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'This will replace your current Artha database '
                  'with the contents of the selected backup.',
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isDark
                    ? scheme.surfaceContainerHigh
                    : const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  _CountRow(
                    icon: Icons.category_outlined,
                    label: 'Categories',
                    count: categories,
                    scheme: scheme,
                  ),
                  _CountRow(
                    icon: Icons.receipt_long_outlined,
                    label: 'Transactions',
                    count: transactions,
                    scheme: scheme,
                  ),
                  _CountRow(
                    icon: Icons.account_balance_wallet_outlined,
                    label: 'Financial sources',
                    count: sources,
                    scheme: scheme,
                  ),
                  _CountRow(
                    icon: Icons.savings_outlined,
                    label: 'Budgets',
                    count: budgets,
                    scheme: scheme,
                  ),
                  _CountRow(
                    icon: Icons.handshake_outlined,
                    label: 'Loans',
                    count: loans,
                    scheme: scheme,
                  ),
                  _CountRow(
                    icon: Icons.payments_outlined,
                    label: 'Loan payments',
                    count: payments,
                    scheme: scheme,
                  ),
                  _CountRow(
                    icon: Icons.settings_outlined,
                    label: 'App settings',
                    count: settings,
                    scheme: scheme,
                    isLast: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: scheme.error.withValues(alpha: isDark ? 0.15 : 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 18,
                    color: scheme.error,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '$totalRecords records will be restored. Export first if you want a copy.',
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.35,
                        fontWeight: FontWeight.w500,
                        color: scheme.error,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      actions: [
        Row(
          children: [
            Expanded(
              child: TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Cancel',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                style: FilledButton.styleFrom(
                  backgroundColor: scheme.error,
                  foregroundColor: scheme.onError,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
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
    );
  }
}

class _CountRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final int count;
  final ColorScheme scheme;
  final bool isLast;

  const _CountRow({
    required this.icon,
    required this.label,
    required this.count,
    required this.scheme,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 10),
      child: Row(
        children: [
          Icon(icon, size: 16, color: scheme.onSurfaceVariant),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          Text(
            count.toString(),
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: scheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}