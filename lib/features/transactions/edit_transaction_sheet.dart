import 'package:drift/drift.dart' as drift;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/category_provider.dart';
import '../../providers/financial_source_provider.dart';
import '../../providers/transaction_controller.dart';
import '../../core/widgets/installed_app_icon.dart';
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
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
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

  void _showError(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedCategoryId == null) {
      _showError('Please select a category.');
      return;
    }

    final amountMinor = _parseAmount(_amountController.text);
    if (amountMinor == null) {
      _showError('Please enter a valid amount.');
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
      await ref
          .read(transactionControllerProvider)
          .updateTransaction(companion);

      if (!mounted) return;

      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      _showError('Failed to update transaction.');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final categories = ref.watch(
      _isExpense ? expenseCategoriesProvider : incomeCategoriesProvider,
    );
    final accentColor = _isExpense ? colorScheme.error : colorScheme.primary;

    return Padding(
      // Lifts the whole sheet above the keyboard.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ---------- Pinned header (drag handle + title) ----------
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: colorScheme.onSurfaceVariant.withValues(
                          alpha: 0.3,
                        ),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Edit transaction',
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Fix anything that was recorded wrong.',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded),
                        style: IconButton.styleFrom(
                          backgroundColor: colorScheme.surfaceContainerHighest
                              .withValues(alpha: 0.4),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // ---------- Scrollable form body ----------
            Flexible(
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(
                            value: 'expense',
                            label: Text('Expense'),
                            icon: Icon(Icons.arrow_upward_rounded),
                          ),
                          ButtonSegment(
                            value: 'income',
                            label: Text('Income'),
                            icon: Icon(Icons.arrow_downward_rounded),
                          ),
                        ],
                        selected: {_type},
                        showSelectedIcon: false,
                        onSelectionChanged: (selection) {
                          FocusManager.instance.primaryFocus?.unfocus();
                          setState(() {
                            _type = selection.first;
                            _selectedCategoryId = null;
                          });
                        },
                      ),
                    ),
                    const SizedBox(height: 14),
                    AmountField(
                      controller: _amountController,
                      color: accentColor,
                    ),
                    const SizedBox(height: 16),
                    _FieldLabel(text: 'Category', colorScheme: colorScheme),
                    const SizedBox(height: 8),
                    categories.when(
                      loading: () => Container(
                        height: 56,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          color: colorScheme.surfaceContainerHighest.withValues(
                            alpha: 0.4,
                          ),
                        ),
                        child: const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                      error: (_, _) => Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          color: colorScheme.errorContainer.withValues(
                            alpha: 0.4,
                          ),
                        ),
                        child: Text(
                          'Unable to load categories.',
                          style: TextStyle(color: colorScheme.error),
                        ),
                      ),
                      data: (items) => CategorySelectorField(
                        categories: items,
                        selectedCategoryId: _selectedCategoryId,
                        onCategorySelected: (categoryId) {
                          FocusManager.instance.primaryFocus?.unfocus();
                          setState(() => _selectedCategoryId = categoryId);
                        },
                      ),
                    ),
                    const SizedBox(height: 14),
                    _FieldLabel(text: 'Account', colorScheme: colorScheme),
                    const SizedBox(height: 8),
                    Consumer(
                      builder: (context, ref, _) {
                        final sources = ref.watch(
                          activeFinancialSourcesProvider,
                        );
                        return sources.when(
                          loading: () => Container(
                            height: 56,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              color: colorScheme.surfaceContainerHighest
                                  .withValues(alpha: 0.4),
                            ),
                            child: const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                          error: (_, _) => Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              color: colorScheme.errorContainer.withValues(
                                alpha: 0.4,
                              ),
                            ),
                            child: Text(
                              'Unable to load accounts.',
                              style: TextStyle(color: colorScheme.error),
                            ),
                          ),
                          data: (items) => _AccountSelectorField(
                            sources: items,
                            selectedSourceId: _selectedFinancialSourceId,
                            onSourceSelected: (sourceId) {
                              FocusManager.instance.primaryFocus?.unfocus();
                              setState(
                                () => _selectedFinancialSourceId = sourceId,
                              );
                            },
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 14),
                    _FieldLabel(
                      text: 'Merchant / Payee',
                      colorScheme: colorScheme,
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _merchantController,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        hintText: 'e.g. Starbucks, Amazon (Optional)',
                        prefixIcon: const Icon(Icons.storefront_outlined),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        filled: true,
                        fillColor: colorScheme.surfaceContainerHighest
                            .withValues(alpha: 0.3),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _FieldLabel(text: 'Date', colorScheme: colorScheme),
                    const SizedBox(height: 8),
                    TransactionDateField(
                      selectedDate: _selectedDate,
                      onTap: _selectDate,
                    ),
                    const SizedBox(height: 14),
                    _FieldLabel(text: 'Note', colorScheme: colorScheme),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _noteController,
                      maxLines: 2,
                      textInputAction: TextInputAction.done,
                      decoration: InputDecoration(
                        hintText: 'Add extra details (Optional)',
                        alignLabelWithHint: true,
                        prefixIcon: const Padding(
                          padding: EdgeInsets.only(bottom: 24),
                          child: Icon(Icons.notes_outlined),
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        filled: true,
                        fillColor: colorScheme.surfaceContainerHighest
                            .withValues(alpha: 0.3),
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      height: 54,
                      child: FilledButton(
                        onPressed: _isSaving
                            ? null
                            : () {
                                FocusManager.instance.primaryFocus?.unfocus();
                                _save();
                              },
                        style: FilledButton.styleFrom(
                          backgroundColor: accentColor,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: _isSaving
                            ? SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppTheme.onAccent(accentColor),
                                ),
                              )
                            : const Text(
                                'Save changes',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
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
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      height: 56,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
        border: Border.all(color: colorScheme.outline.withValues(alpha: 0.2)),
      ),
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        children: [
          _OptionChip(
            label: 'Manual entry',
            isSelected: selectedSourceId == null,
            onTap: () => onSourceSelected(null),
            colorScheme: colorScheme,
            source: FinancialSource(
              id: 0,
              name: 'Manual entry',
              type: 'cash',
              logoPath: null,
              senderId: null,
              parserId: null,
              isActive: false,
              createdAt: DateTime.now(),
              updatedAt: DateTime.now(),
            ),
          ),
          const SizedBox(width: 8),
          ...sources.map(
            (source) => Padding(
              padding: const EdgeInsets.only(right: 8),
              child: _OptionChip(
                label: source.name,
                isSelected: source.id == selectedSourceId,
                onTap: () => onSourceSelected(source.id),
                colorScheme: colorScheme,
                source: source,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OptionChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final ColorScheme colorScheme;
  final FinancialSource source;

  const _OptionChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
    required this.colorScheme,
    required this.source,
  });

  @override
  Widget build(BuildContext context) {
    final logoWidget = _logoWidget();

    return Material(
      color: isSelected ? colorScheme.primaryContainer : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(width: 22, height: 22, child: logoWidget),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: isSelected
                      ? colorScheme.onPrimaryContainer
                      : colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _logoWidget() {
    final packageName = _packageFromLogoPath(source.logoPath);

    if (packageName != null) {
      return InstalledAppIcon(
        packageName: packageName,
        size: 22,
        borderRadius: BorderRadius.circular(6),
        fallback: _typedIcon(source.type),
      );
    }

    return _typedIcon(source.type);
  }

  Widget _typedIcon(String type) {
    final icon = switch (type) {
      'bank' => Icons.account_balance_rounded,
      'wallet' => Icons.account_balance_wallet_rounded,
      'cash' => Icons.payments_rounded,
      _ => Icons.account_balance_outlined,
    };

    return Icon(
      icon,
      size: 20,
      color: isSelected
          ? colorScheme.onPrimaryContainer
          : colorScheme.onSurfaceVariant,
    );
  }

  static String? _packageFromLogoPath(String? logoPath) {
    const prefix = 'app://';
    if (logoPath == null || !logoPath.startsWith(prefix)) return null;
    final packageName = logoPath.substring(prefix.length);
    return packageName.isEmpty ? null : packageName;
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;
  final ColorScheme colorScheme;

  const _FieldLabel({required this.text, required this.colorScheme});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
        fontWeight: FontWeight.w600,
        color: colorScheme.onSurfaceVariant,
      ),
    );
  }
}
