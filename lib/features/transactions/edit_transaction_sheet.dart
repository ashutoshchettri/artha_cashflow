import 'package:drift/drift.dart' as drift;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../providers/category_provider.dart';
import '../../providers/transaction_controller.dart';
import 'widgets/amount_field.dart';
import 'widgets/category_selector_field.dart';
import 'widgets/transaction_date_field.dart';

/// Opens the edit sheet for [transaction].
///
/// Resolves to `true` when the transaction was saved, so the caller can close
/// any sheet it opened on top of.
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

/// Lets the user correct a wrongly recorded transaction: its amount, whether
/// it was an expense or income, its category, payee, note and date.
class EditTransactionSheet extends ConsumerStatefulWidget {
  final Transaction transaction;

  const EditTransactionSheet({
    super.key,
    required this.transaction,
  });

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
  late DateTime _selectedDate;
  bool _isSaving = false;

  bool get _isExpense => _type == 'expense';

  @override
  void initState() {
    super.initState();

    final transaction = widget.transaction;

    // A transfer has no expense/income direction, so the picker starts from
    // expense when one is edited.
    _type = transaction.type == 'income' ? 'income' : 'expense';
    _selectedCategoryId = transaction.categoryId;
    _selectedDate = transaction.transactionDate;

    _amountController = TextEditingController(
      text: _amountInput(transaction.amountMinor),
    );
    _merchantController = TextEditingController(
      text: transaction.merchant ?? '',
    );
    _noteController = TextEditingController(
      text: transaction.note ?? '',
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    _merchantController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  /// Seeds the amount field with the stored minor units, dropping the decimals
  /// when the amount is a whole number so the field reads `100`, not `100.00`.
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

    // Every column is included so the replace() in the DAO rewrites the full
    // row — id, source and timestamps are preserved rather than defaulted.
    final companion = TransactionsCompanion(
      id: drift.Value(transaction.id),
      categoryId: drift.Value(_selectedCategoryId),
      financialSourceId: drift.Value(transaction.financialSourceId),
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
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.92,
        ),
        child: Form(
          key: _formKey,
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colorScheme.onSurfaceVariant.withValues(alpha: 0.3),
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
                      backgroundColor:
                          colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Expense / income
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
                      // Categories belong to one side, so a switch invalidates
                      // the current pick.
                      _selectedCategoryId = null;
                    });
                  },
                ),
              ),
              const SizedBox(height: 20),

              AmountField(
                controller: _amountController,
                color: accentColor,
              ),
              const SizedBox(height: 24),

              // Category
              _FieldLabel(text: 'Category', colorScheme: colorScheme),
              const SizedBox(height: 8),
              categories.when(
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
                    color: colorScheme.errorContainer.withValues(alpha: 0.4),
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
              const SizedBox(height: 20),

              // Merchant
              _FieldLabel(text: 'Merchant / Payee', colorScheme: colorScheme),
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
                  fillColor:
                      colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                ),
              ),
              const SizedBox(height: 20),

              // Date
              _FieldLabel(text: 'Date', colorScheme: colorScheme),
              const SizedBox(height: 8),
              TransactionDateField(
                selectedDate: _selectedDate,
                onTap: _selectDate,
              ),
              const SizedBox(height: 20),

              // Note
              _FieldLabel(text: 'Note', colorScheme: colorScheme),
              const SizedBox(height: 8),
              TextFormField(
                controller: _noteController,
                maxLines: 3,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  hintText: 'Add extra details (Optional)',
                  alignLabelWithHint: true,
                  prefixIcon: const Padding(
                    padding: EdgeInsets.only(bottom: 40),
                    child: Icon(Icons.notes_outlined),
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  filled: true,
                  fillColor:
                      colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                ),
              ),
              const SizedBox(height: 28),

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
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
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
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;
  final ColorScheme colorScheme;

  const _FieldLabel({
    required this.text,
    required this.colorScheme,
  });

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
