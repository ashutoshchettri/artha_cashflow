import 'package:drift/drift.dart' as drift;
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/home_provider.dart';
import '../../core/database/app_database.dart';
import '../../core/widgets/app_app_bar.dart';
import '../../providers/category_provider.dart';
import '../../providers/currency_provider.dart';
import '../../providers/financial_source_provider.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/transaction_controller.dart';
import '../../core/widgets/installed_app_icon.dart';
import 'widgets/amount_field.dart';
import 'widgets/category_selector_field.dart';
import 'widgets/transaction_date_field.dart';

class AddTransactionPage extends StatelessWidget {
  final String type;

  const AddTransactionPage({super.key, required this.type});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppAppBar(
        title: type == 'expense' ? 'Add Expense' : 'Add Income',
      ),
      body: AddTransactionForm(
        type: type,
        onSaved: () => Navigator.of(context).pop(true),
      ),
    );
  }
}

class AddTransactionForm extends ConsumerStatefulWidget {
  final String type;
  final VoidCallback onSaved;

  const AddTransactionForm({
    super.key,
    required this.type,
    required this.onSaved,
  });

  bool get isExpense => type == 'expense';

  @override
  ConsumerState<AddTransactionForm> createState() => _AddTransactionFormState();
}

class _AddTransactionFormState extends ConsumerState<AddTransactionForm>
    with AutomaticKeepAliveClientMixin {
  final _formKey = GlobalKey<FormState>();

  final _amountController = TextEditingController();
  final _merchantController = TextEditingController();
  final _noteController = TextEditingController();

  int? _selectedCategoryId;
  int? _selectedFinancialSourceId;
  DateTime _selectedDate = DateTime.now();
  bool _isSaving = false;

  @override
  bool get wantKeepAlive => true;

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
        financialSourceId: _selectedFinancialSourceId == null
            ? const drift.Value(null)
            : drift.Value(_selectedFinancialSourceId!),
        transactionDate: drift.Value(_selectedDate),
        source: const drift.Value('manual'),
        isConfirmed: const drift.Value(true),
        createdAt: drift.Value(now),
        updatedAt: drift.Value(now),
      );

      await ref.read(transactionControllerProvider).addTransaction(transaction);

      ref.invalidate(homeOverviewProvider);
      ref.invalidate(todayTransactionsProvider);

      if (!mounted) return;

      widget.onSaved();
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
    final scheme = Theme.of(context).colorScheme;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(
                Icons.error_outline_rounded,
                color: scheme.onErrorContainer,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(
                    color: scheme.onErrorContainer,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: scheme.errorContainer,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    final categories = ref.watch(
      widget.isExpense ? expenseCategoriesProvider : incomeCategoriesProvider,
    );

    final scheme = Theme.of(context).colorScheme;

    // Matches the transaction list: expenses read red, income reads primary.
    final accentColor = widget.isExpense ? scheme.error : scheme.primary;
    final onAccent = AppTheme.onAccent(accentColor);
    final title = widget.isExpense ? 'Add Expense' : 'Add Income';

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            AmountField(controller: _amountController, color: accentColor),
            const SizedBox(height: 28),

            const _FieldLabel('Category'),
            const SizedBox(height: 10),
            categories.when(
              loading: () => const _LoadingPanel(),
              error: (_, _) =>
              const _ErrorPanel(message: 'Unable to load categories.'),
              data: (items) => CategorySelectorField(
                categories: items,
                selectedCategoryId: _selectedCategoryId,
                onCategorySelected: (categoryId) {
                  FocusManager.instance.primaryFocus?.unfocus();
                  setState(() => _selectedCategoryId = categoryId);
                },
              ),
            ),
            const SizedBox(height: 24),

            const _FieldLabel('Account'),
            const SizedBox(height: 10),
            Consumer(
              builder: (context, ref, _) {
                final sources = ref.watch(activeFinancialSourcesProvider);
                return sources.when(
                  loading: () => const _LoadingPanel(),
                  error: (_, _) =>
                  const _ErrorPanel(message: 'Unable to load accounts.'),
                  data: (items) => _AccountSelectorField(
                    sources: items,
                    selectedSourceId: _selectedFinancialSourceId,
                    onSourceSelected: (sourceId) {
                      FocusManager.instance.primaryFocus?.unfocus();
                      setState(() => _selectedFinancialSourceId = sourceId);
                    },
                  ),
                );
              },
            ),
            const SizedBox(height: 24),

            const _FieldLabel('Merchant / Payee'),
            const SizedBox(height: 10),
            TextFormField(
              controller: _merchantController,
              textInputAction: TextInputAction.next,
              decoration: _fieldDecoration(
                context,
                hint: 'e.g. Starbucks, Amazon (Optional)',
                prefix: const Icon(Icons.storefront_outlined),
              ),
            ),
            const SizedBox(height: 24),

            const _FieldLabel('Date'),
            const SizedBox(height: 10),
            TransactionDateField(
              selectedDate: _selectedDate,
              onTap: _selectDate,
            ),
            const SizedBox(height: 24),

            const _FieldLabel('Note'),
            const SizedBox(height: 10),
            TextFormField(
              controller: _noteController,
              maxLines: 3,
              textInputAction: TextInputAction.done,
              decoration: _fieldDecoration(
                context,
                hint: 'Add extra details (Optional)',
                prefix: const Padding(
                  padding: EdgeInsets.only(bottom: 40),
                  child: Icon(Icons.notes_outlined),
                ),
                alignHint: true,
              ),
            ),
            const SizedBox(height: 32),

            SizedBox(
              height: 56,
              child: FilledButton(
                onPressed: _isSaving
                    ? null
                    : () {
                  FocusManager.instance.primaryFocus?.unfocus();
                  _saveTransaction();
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
                    : Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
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

// ─────────────────────────────────────────────────────────────────────────
// Building blocks
// ─────────────────────────────────────────────────────────────────────────

/// Filled, fully rounded text field style shared by the text inputs.
InputDecoration _fieldDecoration(
    BuildContext context, {
      required String hint,
      required Widget prefix,
      bool alignHint = false,
    }) {
  final scheme = Theme.of(context).colorScheme;

  OutlineInputBorder border([BorderSide side = BorderSide.none]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(24),
        borderSide: side,
      );

  return InputDecoration(
    hintText: hint,
    alignLabelWithHint: alignHint,
    prefixIcon: prefix,
    filled: true,
    fillColor: scheme.surfaceContainerHigh,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
    border: border(),
    enabledBorder: border(),
    focusedBorder: border(BorderSide(color: scheme.primary, width: 2)),
  );
}

class _FieldLabel extends StatelessWidget {
  final String text;

  const _FieldLabel(this.text);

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

class _LoadingPanel extends StatelessWidget {
  const _LoadingPanel();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      height: 56,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        color: scheme.surfaceContainerHigh,
      ),
      child: const SizedBox(
        width: 22,
        height: 22,
        child: CircularProgressIndicator(strokeWidth: 2),
      ),
    );
  }
}

class _ErrorPanel extends StatelessWidget {
  final String message;

  const _ErrorPanel({required this.message});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        color: scheme.errorContainer,
      ),
      child: Row(
        children: [
          Icon(
            Icons.error_outline_rounded,
            size: 20,
            color: scheme.onErrorContainer,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: scheme.onErrorContainer,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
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
    final manual = FinancialSource(
      id: 0,
      name: 'Manual entry',
      type: 'cash',
      logoPath: null,
      senderId: null,
      parserId: null,
      isActive: false,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    final options = <FinancialSource>[manual, ...sources];

    return SizedBox(
      height: 52,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: options.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final source = options[index];
          final isManual = index == 0;

          return _OptionChip(
            label: source.name,
            isSelected: isManual
                ? selectedSourceId == null
                : source.id == selectedSourceId,
            onTap: () => onSourceSelected(isManual ? null : source.id),
            source: source,
          );
        },
      ),
    );
  }
}

class _OptionChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final FinancialSource source;

  const _OptionChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
    required this.source,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final fg = isSelected
        ? scheme.onPrimaryContainer
        : scheme.onSurfaceVariant;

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
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(width: 24, height: 24, child: _logoWidget(fg)),
                    const SizedBox(width: 8),
                    Text(
                      label,
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: fg,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _logoWidget(Color fg) {
    final packageName = _packageFromLogoPath(source.logoPath);

    if (packageName != null) {
      return InstalledAppIcon(
        packageName: packageName,
        size: 24,
        borderRadius: BorderRadius.circular(8),
        fallback: _typedIcon(source.type, fg),
      );
    }

    return _typedIcon(source.type, fg);
  }

  Widget _typedIcon(String type, Color fg) {
    final icon = switch (type) {
      'bank' => Icons.account_balance_rounded,
      'wallet' => Icons.account_balance_wallet_rounded,
      'cash' => Icons.payments_rounded,
      _ => Icons.account_balance_outlined,
    };

    return Icon(icon, size: 20, color: fg);
  }

  static String? _packageFromLogoPath(String? logoPath) {
    const prefix = 'app://';
    if (logoPath == null || !logoPath.startsWith(prefix)) return null;
    final packageName = logoPath.substring(prefix.length);
    return packageName.isEmpty ? null : packageName;
  }
}