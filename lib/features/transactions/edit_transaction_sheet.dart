import 'package:drift/drift.dart' as drift;
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/widgets/installed_app_icon.dart';
import '../../providers/category_provider.dart';
import '../../providers/financial_source_provider.dart';
import '../../providers/transaction_controller.dart';
import '../settings/widgets/expressive_bits.dart';
import 'widgets/amount_field.dart';
import 'widgets/category_selector_field.dart';
import 'widgets/transaction_date_field.dart';

Future<bool?> showEditTransactionSheet(
    BuildContext context,
    Transaction transaction,
    ) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(36)),
    ),
    showDragHandle: false,
    builder: (_) => EditTransactionSheet(transaction: transaction),
  );
}

class EditTransactionSheet extends ConsumerStatefulWidget {
  final Transaction transaction;

  const EditTransactionSheet({super.key, required this.transaction});

  @override
  ConsumerState<EditTransactionSheet> createState() =>
      _EditTransactionSheetState();
}

class _EditTransactionSheetState extends ConsumerState<EditTransactionSheet> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _amountController;
  late final TextEditingController _merchantController;
  late final TextEditingController _noteController;

  late String _type;
  int? _selectedCategoryId;
  int? _selectedFinancialSourceId;
  late DateTime _selectedDate;
  bool _isSaving = false;

  bool get _isExpense => _type == 'expense';

  @override
  void initState() {
    super.initState();

    final transaction = widget.transaction;

    _type = transaction.type == 'income' ? 'income' : 'expense';
    _selectedCategoryId = transaction.categoryId;
    _selectedFinancialSourceId = transaction.financialSourceId;
    _selectedDate = transaction.transactionDate;

    _amountController = TextEditingController(
      text: _amountInput(transaction.amountMinor),
    );
    _merchantController = TextEditingController(
      text: transaction.merchant ?? '',
    );
    _noteController = TextEditingController(text: transaction.note ?? '');
  }

  @override
  void dispose() {
    _amountController.dispose();
    _merchantController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  String _amountInput(int amountMinor) {
    return amountMinor % 100 == 0
        ? (amountMinor ~/ 100).toString()
        : (amountMinor / 100).toStringAsFixed(2);
  }

  int? _parseAmount(String value) {
    final cleaned = value.trim().replaceAll(',', '');
    if (cleaned.isEmpty) return null;
    final parsed = double.tryParse(cleaned);
    if (parsed == null || parsed <= 0) return null;
    return (parsed * 100).round();
  }

  Future<void> _selectDate() async {
    FocusManager.instance.primaryFocus?.unfocus();

    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );

    if (picked == null) return;

    setState(() {
      _selectedDate = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _selectedDate.hour,
        _selectedDate.minute,
      );
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedCategoryId == null) {
      _snack(context, 'Please select a category.', isError: true);
      return;
    }

    final amountMinor = _parseAmount(_amountController.text);
    if (amountMinor == null) {
      _snack(context, 'Please enter a valid amount.', isError: true);
      return;
    }

    setState(() => _isSaving = true);

    final transaction = widget.transaction;
    final merchant = _merchantController.text.trim();
    final note = _noteController.text.trim();

    final companion = TransactionsCompanion(
      id: drift.Value(transaction.id),
      categoryId: drift.Value(_selectedCategoryId),
      financialSourceId: _selectedFinancialSourceId == null
          ? const drift.Value(null)
          : drift.Value(_selectedFinancialSourceId!),
      type: drift.Value(_type),
      amountMinor: drift.Value(amountMinor),
      currency: drift.Value(transaction.currency),
      merchant: drift.Value(merchant.isEmpty ? null : merchant),
      note: drift.Value(note.isEmpty ? null : note),
      transactionDate: drift.Value(_selectedDate),
      source: drift.Value(transaction.source),
      sourceReference: drift.Value(transaction.sourceReference),
      rawMessage: drift.Value(transaction.rawMessage),
      isConfirmed: drift.Value(transaction.isConfirmed),
      createdAt: drift.Value(transaction.createdAt),
      updatedAt: drift.Value(DateTime.now()),
    );

    try {
      await ref.read(transactionControllerProvider).updateTransaction(companion);

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      _snack(context, 'Failed to update transaction.', isError: true);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final m3e = M3ETheme.of(context);

    final categories = ref.watch(
      _isExpense ? expenseCategoriesProvider : incomeCategoriesProvider,
    );
    final sourcesAsync = ref.watch(activeFinancialSourcesProvider);

    final accentColor = _isExpense ? scheme.error : scheme.primary;
    final onAccent = _isExpense ? scheme.onError : scheme.onPrimary;

    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final safeBottom = MediaQuery.paddingOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Header ────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SheetHandle(),
                  const SizedBox(height: 18),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      ScallopBadge(
                        key: ValueKey(_type),
                        icon: Icons.edit_rounded,
                        accent: accentColor,
                        size: 48,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Edit transaction',
                              style: m3e.typography.emphasized.titleLarge
                                  .copyWith(color: scheme.onSurface),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Fix anything that was recorded wrong.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        tooltip: 'Close',
                        icon: const Icon(Icons.close_rounded, size: 22),
                        style: IconButton.styleFrom(
                          backgroundColor: scheme.surfaceContainerHighest,
                          foregroundColor: scheme.onSurface,
                          fixedSize: const Size(44, 44),
                          shape: const CircleBorder(),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // ── Scrollable fields ─────────────────────────────────────
            Flexible(
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _SectionLabel(text: 'Type'),
                    const SizedBox(height: 10),
                    _TypeSwitcher(
                      value: _type,
                      onChanged: (value) {
                        if (value == _type) return;
                        FocusManager.instance.primaryFocus?.unfocus();
                        setState(() {
                          _type = value;
                          _selectedCategoryId = null;
                        });
                      },
                    ),
                    const SizedBox(height: 22),
                    const _SectionLabel(text: 'Amount'),
                    const SizedBox(height: 10),
                    AmountField(
                      controller: _amountController,
                      color: accentColor,
                    ),
                    const SizedBox(height: 22),
                    const _SectionLabel(text: 'Category'),
                    const SizedBox(height: 10),
                    categories.when(
                      loading: () => const _LoadingBox(),
                      error: (_, _) =>
                      const _ErrorBox(message: 'Unable to load categories.'),
                      data: (items) => CategorySelectorField(
                        categories: items,
                        selectedCategoryId: _selectedCategoryId,
                        onCategorySelected: (categoryId) {
                          FocusManager.instance.primaryFocus?.unfocus();
                          setState(() => _selectedCategoryId = categoryId);
                        },
                      ),
                    ),
                    const SizedBox(height: 22),
                    const _SectionLabel(text: 'Account'),
                    const SizedBox(height: 10),
                    sourcesAsync.when(
                      loading: () => const _LoadingBox(),
                      error: (_, _) =>
                      const _ErrorBox(message: 'Unable to load accounts.'),
                      data: (items) => _AccountSelectorField(
                        sources: items,
                        selectedSourceId: _selectedFinancialSourceId,
                        onSourceSelected: (sourceId) {
                          FocusManager.instance.primaryFocus?.unfocus();
                          setState(() => _selectedFinancialSourceId = sourceId);
                        },
                      ),
                    ),
                    const SizedBox(height: 22),
                    const _SectionLabel(text: 'Details'),
                    const SizedBox(height: 10),
                    _PillField(
                      controller: _merchantController,
                      hintText: 'Merchant or payee',
                      icon: Icons.storefront_outlined,
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: 10),
                    TransactionDateField(
                      selectedDate: _selectedDate,
                      onTap: _selectDate,
                    ),
                    const SizedBox(height: 10),
                    _PillField(
                      controller: _noteController,
                      hintText: 'Add a note',
                      icon: Icons.notes_outlined,
                      maxLines: 2,
                      textInputAction: TextInputAction.done,
                    ),
                  ],
                ),
              ),
            ),

            // ── Pinned save button ────────────────────────────────────
            Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                8,
                20,
                16 + (keyboard > 0 ? 0 : safeBottom),
              ),
              child: SizedBox(
                height: 56,
                child: FilledButton(
                  onPressed: _isSaving
                      ? null
                      : () {
                    FocusManager.instance.primaryFocus?.unfocus();
                    _save();
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: accentColor,
                    foregroundColor: onAccent,
                    shape: const StadiumBorder(),
                  ),
                  child: _isSaving
                      ? SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: onAccent,
                    ),
                  )
                      : const Text(
                    'Save changes',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;

  const _SectionLabel({required this.text});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final m3e = M3ETheme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Text(
        text,
        style: m3e.typography.emphasized.titleSmall.copyWith(
          color: scheme.primary,
        ),
      ),
    );
  }
}

/// Two-option pill with a thumb that slides between Expense and Income.
class _TypeSwitcher extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;

  const _TypeSwitcher({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isExpense = value == 'expense';

    return Material(
      color: scheme.surfaceContainerHigh,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        height: 56,
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Stack(
            children: [
              AnimatedAlign(
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOutCubic,
                alignment: isExpense
                    ? Alignment.centerLeft
                    : Alignment.centerRight,
                child: FractionallySizedBox(
                  widthFactor: 0.5,
                  heightFactor: 1,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 280),
                    curve: Curves.easeOutCubic,
                    decoration: BoxDecoration(
                      color: isExpense
                          ? scheme.errorContainer
                          : scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: _TypeSegment(
                      label: 'Expense',
                      icon: Icons.arrow_upward_rounded,
                      selected: isExpense,
                      selectedColor: scheme.onErrorContainer,
                      onTap: () => onChanged('expense'),
                    ),
                  ),
                  Expanded(
                    child: _TypeSegment(
                      label: 'Income',
                      icon: Icons.arrow_downward_rounded,
                      selected: !isExpense,
                      selectedColor: scheme.onPrimaryContainer,
                      onTap: () => onChanged('income'),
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

class _TypeSegment extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final Color selectedColor;
  final VoidCallback onTap;

  const _TypeSegment({
    required this.label,
    required this.icon,
    required this.selected,
    required this.selectedColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = selected ? selectedColor : theme.colorScheme.onSurfaceVariant;

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 8),
              Text(
                label,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LoadingBox extends StatelessWidget {
  const _LoadingBox();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      height: 56,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(24),
      ),
      child: SizedBox(
        width: 22,
        height: 22,
        child: CircularProgressIndicator(strokeWidth: 2, color: scheme.primary),
      ),
    );
  }
}

class _ErrorBox extends StatelessWidget {
  final String message;

  const _ErrorBox({required this.message});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Icon(
            Icons.error_outline_rounded,
            size: 18,
            color: scheme.onErrorContainer,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onErrorContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PillField extends StatelessWidget {
  final TextEditingController controller;
  final String hintText;
  final IconData icon;
  final int maxLines;
  final TextInputAction? textInputAction;

  const _PillField({
    required this.controller,
    required this.hintText,
    required this.icon,
    this.maxLines = 1,
    this.textInputAction,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    OutlineInputBorder border([BorderSide side = BorderSide.none]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: side,
        );

    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      textInputAction: textInputAction,
      style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
      decoration: InputDecoration(
        hintText: hintText,
        prefixIcon: Icon(icon),
        filled: true,
        fillColor: scheme.surfaceContainerHigh,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: border(),
        enabledBorder: border(),
        focusedBorder: border(BorderSide(color: scheme.primary, width: 2)),
        errorBorder: border(BorderSide(color: scheme.error, width: 1.5)),
        focusedErrorBorder: border(BorderSide(color: scheme.error, width: 2)),
      ),
    );
  }
}

class _AccountSelectorField extends StatelessWidget {
  final List<FinancialSource> sources;
  final int? selectedSourceId;
  final ValueChanged<int?> onSourceSelected;

  const _AccountSelectorField({
    required this.sources,
    required this.selectedSourceId,
    required this.onSourceSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _AccountChip(
            label: 'Manual entry',
            icon: Icons.edit_outlined,
            isSelected: selectedSourceId == null,
            onTap: () => onSourceSelected(null),
          ),
          for (final source in sources) ...[
            const SizedBox(width: 8),
            _AccountChip(
              label: source.name,
              logoPath: source.logoPath,
              type: source.type,
              isSelected: source.id == selectedSourceId,
              onTap: () => onSourceSelected(source.id),
            ),
          ],
        ],
      ),
    );
  }
}

class _AccountChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final String? logoPath;
  final String? type;
  final bool isSelected;
  final VoidCallback onTap;

  const _AccountChip({
    required this.label,
    this.icon,
    this.logoPath,
    this.type,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final fg = isSelected ? scheme.onPrimaryContainer : scheme.onSurfaceVariant;

    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: isSelected
              ? scheme.primaryContainer
              : scheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(999),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(width: 24, height: 24, child: _buildLogo(fg)),
                  const SizedBox(width: 8),
                  Text(
                    label,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: fg,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLogo(Color fg) {
    if (icon != null) {
      return Icon(icon, size: 20, color: fg);
    }

    final packageName = _packageFromLogoPath(logoPath);

    if (packageName != null) {
      return InstalledAppIcon(
        packageName: packageName,
        size: 24,
        borderRadius: BorderRadius.circular(8),
        fallback: _typedIcon(type, fg),
      );
    }

    return _typedIcon(type, fg);
  }

  Widget _typedIcon(String? type, Color fg) {
    final iconData = switch (type) {
      'bank' => Icons.account_balance_rounded,
      'wallet' => Icons.account_balance_wallet_rounded,
      'cash' => Icons.payments_rounded,
      _ => Icons.account_balance_outlined,
    };

    return Icon(iconData, size: 20, color: fg);
  }

  static String? _packageFromLogoPath(String? logoPath) {
    const prefix = 'app://';
    if (logoPath == null || !logoPath.startsWith(prefix)) return null;
    final packageName = logoPath.substring(prefix.length);
    return packageName.isEmpty ? null : packageName;
  }
}