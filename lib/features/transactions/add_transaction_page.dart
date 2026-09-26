import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:drift/drift.dart' as drift;

import '../../core/database/app_database.dart';
import '../../providers/category_provider.dart';
import '../../providers/transaction_controller.dart';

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

class _AddTransactionPageState
    extends ConsumerState<AddTransactionPage> {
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
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedCategoryId == null) {
      _showError('Please select a category.');
      return;
    }

    final amountMinor = _parseAmount(
      _amountController.text,
    );

    if (amountMinor == null || amountMinor <= 0) {
      _showError('Please enter a valid amount.');
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final now = DateTime.now();

      final transaction = TransactionsCompanion(
        categoryId: drift.Value(_selectedCategoryId!),
        type: drift.Value(widget.type),
        amountMinor: drift.Value(amountMinor),
        currency: const drift.Value('NPR'),
        merchant: _merchantController.text.trim().isEmpty
            ? const drift.Value(null)
            : drift.Value(
          _merchantController.text.trim(),
        ),
        note: _noteController.text.trim().isEmpty
            ? const drift.Value(null)
            : drift.Value(
          _noteController.text.trim(),
        ),
        transactionDate: drift.Value(_selectedDate),
        source: const drift.Value('manual'),
        isConfirmed: const drift.Value(true),
        createdAt: drift.Value(now),
        updatedAt: drift.Value(now),
      );

      await ref
          .read(transactionControllerProvider)
          .addTransaction(transaction);

      if (!mounted) {
        return;
      }

      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) {
        return;
      }

      _showError('Failed to save transaction.');
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  int? _parseAmount(String value) {
    final cleaned = value
        .trim()
        .replaceAll(',', '');

    if (cleaned.isEmpty) {
      return null;
    }

    final parsed = double.tryParse(cleaned);

    if (parsed == null || parsed <= 0) {
      return null;
    }

    return (parsed * 100).round();
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );

    if (picked == null) {
      return;
    }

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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(
      widget.isExpense
          ? expenseCategoriesProvider
          : incomeCategoriesProvider,
    );

    final color = widget.isExpense
        ? Theme.of(context).colorScheme.primary
        : Theme.of(context).colorScheme.secondary;

    final title =
    widget.isExpense ? 'Add Expense' : 'Add Income';

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            20,
            8,
            20,
            32,
          ),
          children: [
            _AmountField(
              controller: _amountController,
              color: color,
              isExpense: widget.isExpense,
            ),

            const SizedBox(height: 24),

            Text(
              'Category',
              style: Theme.of(context)
                  .textTheme
                  .titleSmall
                  ?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),

            const SizedBox(height: 8),

            categories.when(
              data: (items) {
                if (items.isEmpty) {
                  return _EmptyCategoryMessage(
                    isExpense: widget.isExpense,
                  );
                }

                return DropdownButtonFormField<int>(
                  value: _selectedCategoryId,
                  decoration: InputDecoration(
                    hintText: 'Select category',
                    prefixIcon: const Icon(
                      Icons.category_outlined,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  items: items.map((category) {
                    return DropdownMenuItem<int>(
                      value: category.id,
                      child: Row(
                        children: [
                          if (category.icon != null &&
                              category.icon!.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(
                                right: 8,
                              ),
                              child: Text(
                                category.icon!,
                              ),
                            ),
                          Text(category.name),
                        ],
                      ),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _selectedCategoryId = value;
                    });
                  },
                  validator: (value) {
                    if (value == null) {
                      return 'Select a category';
                    }

                    return null;
                  },
                );
              },
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: CircularProgressIndicator(),
                ),
              ),
              error: (_, __) => const Text(
                'Unable to load categories.',
              ),
            ),

            const SizedBox(height: 20),

            TextFormField(
              controller: _merchantController,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: 'Merchant',
                hintText: 'Optional',
                prefixIcon: const Icon(
                  Icons.storefront_outlined,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),

            const SizedBox(height: 20),

            InkWell(
              onTap: _selectDate,
              borderRadius: BorderRadius.circular(16),
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: 'Date',
                  prefixIcon: const Icon(
                    Icons.calendar_today_outlined,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(
                  DateFormat(
                    'MMM d, yyyy',
                  ).format(_selectedDate),
                ),
              ),
            ),

            const SizedBox(height: 20),

            TextFormField(
              controller: _noteController,
              maxLines: 3,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                labelText: 'Note',
                hintText: 'Optional',
                alignLabelWithHint: true,
                prefixIcon: const Padding(
                  padding: EdgeInsets.only(
                    bottom: 40,
                  ),
                  child: Icon(
                    Icons.notes_outlined,
                  ),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),

            const SizedBox(height: 28),

            SizedBox(
              height: 54,
              child: FilledButton(
                onPressed:
                _isSaving ? null : _saveTransaction,
                style: FilledButton.styleFrom(
                  backgroundColor: color,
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
                    fontWeight: FontWeight.w600,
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

class _AmountField extends StatelessWidget {
  final TextEditingController controller;
  final Color color;
  final bool isExpense;

  const _AmountField({
    required this.controller,
    required this.color,
    required this.isExpense,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        20,
        18,
        20,
        14,
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(20),
      ),
      child: TextFormField(
        controller: controller,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(
          decimal: true,
        ),
        inputFormatters: [
          FilteringTextInputFormatter.allow(
            RegExp(r'^\d*\.?\d{0,2}'),
          ),
        ],
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 36,
          fontWeight: FontWeight.w700,
          color: color,
        ),
        decoration: InputDecoration(
          prefixText: 'NPR ',
          prefixStyle: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w600,
            color: color.withOpacity(0.7),
          ),
          hintText: '0.00',
          hintStyle: TextStyle(
            fontSize: 36,
            fontWeight: FontWeight.w700,
            color: color.withOpacity(0.35),
          ),
          border: InputBorder.none,
        ),
        validator: (value) {
          if (value == null || value.trim().isEmpty) {
            return 'Enter an amount';
          }

          return null;
        },
      ),
    );
  }
}

class _EmptyCategoryMessage extends StatelessWidget {
  final bool isExpense;

  const _EmptyCategoryMessage({
    required this.isExpense,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context)
            .colorScheme
            .surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        isExpense
            ? 'No expense categories available.'
            : 'No income categories available.',
      ),
    );
  }
}