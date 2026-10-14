import 'package:drift/drift.dart' as drift;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/home_provider.dart';
import '../../core/database/app_database.dart';
import '../../core/widgets/app_app_bar.dart';
import '../../providers/category_provider.dart';
import '../../providers/currency_provider.dart';
import '../../providers/transaction_controller.dart';
import 'widgets/amount_field.dart';
import 'widgets/category_selector_field.dart';
import 'widgets/transaction_date_field.dart';

class AddTransactionPage extends ConsumerStatefulWidget {
  final String type;

  const AddTransactionPage({
    super.key,
    required this.type,
  });

  bool get isExpense => type == 'expense';

  @override
  ConsumerState<AddTransactionPage> createState() =>
      _AddTransactionPageState();
}

class _AddTransactionPageState extends ConsumerState<AddTransactionPage> {
  final _formKey = GlobalKey<FormState>();

  final _amountController = TextEditingController();
  final _merchantController = TextEditingController();
  final _noteController = TextEditingController();

  int? _selectedCategoryId;
  DateTime _selectedDate = DateTime.now();
  bool _isSaving = false;

  @override
  void dispose() {
    _amountController.dispose();
    _merchantController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _saveTransaction() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedCategoryId == null) {
      _showError('Please select a category.');
      return;
    }

    final amountMinor = _parseAmount(_amountController.text);
    if (amountMinor == null || amountMinor <= 0) {
      _showError('Please enter a valid amount.');
      return;
    }

    setState(() => _isSaving = true);

    try {
      final now = DateTime.now();

      final transaction = TransactionsCompanion(
        categoryId: drift.Value(_selectedCategoryId!),
        type: drift.Value(widget.type),
        amountMinor: drift.Value(amountMinor),
        currency: drift.Value(ref.read(selectedCurrencyProvider).code),
        merchant: _merchantController.text.trim().isEmpty
            ? const drift.Value(null)
            : drift.Value(_merchantController.text.trim()),
        note: _noteController.text.trim().isEmpty
            ? const drift.Value(null)
            : drift.Value(_noteController.text.trim()),
        transactionDate: drift.Value(_selectedDate),
        source: const drift.Value('manual'),
        isConfirmed: const drift.Value(true),
        createdAt: drift.Value(now),
        updatedAt: drift.Value(now),
      );

      await ref
          .read(transactionControllerProvider)
          .addTransaction(transaction);

      // Refresh the home screen data.
      ref.invalidate(homeOverviewProvider);
      ref.invalidate(todayTransactionsProvider);

      if (!mounted) return;

      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      _showError('Failed to save transaction.');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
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

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(
      widget.isExpense ? expenseCategoriesProvider : incomeCategoriesProvider,
    );

    final colorScheme = Theme.of(context).colorScheme;
    final accentColor =
        widget.isExpense ? colorScheme.primary : colorScheme.tertiary;
    final title = widget.isExpense ? 'Add Expense' : 'Add Income';

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: Scaffold(
        appBar: AppAppBar(title: title),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            children: [
              AmountField(
                controller: _amountController,
                color: accentColor,
              ),
              const SizedBox(height: 24),

              // Category
              Text(
                'Category',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurfaceVariant,
                    ),
              ),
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
              Text(
                'Merchant / Payee',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurfaceVariant,
                    ),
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
                  fillColor:
                      colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                ),
              ),

              const SizedBox(height: 20),

              // Date
              Text(
                'Date',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: 8),
              TransactionDateField(
                selectedDate: _selectedDate,
                onTap: _selectDate,
              ),

              const SizedBox(height: 20),

              // Note
              Text(
                'Note',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurfaceVariant,
                    ),
              ),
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

              const SizedBox(height: 32),

              // Submit
              SizedBox(
                height: 54,
                child: FilledButton(
                  onPressed: _isSaving
                      ? null
                      : () {
                          FocusManager.instance.primaryFocus?.unfocus();
                          _saveTransaction();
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
                      : Text(
                          title,
                          style: const TextStyle(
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