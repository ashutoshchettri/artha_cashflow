import 'package:drift/drift.dart' show Value;
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/currency/currency.dart';
import '../../../core/database/app_database.dart';
import '../../../providers/currency_provider.dart';
import '../../../providers/loan_controller.dart';
import '../../settings/widgets/expressive_bits.dart';

class AddLoanSheet extends ConsumerStatefulWidget {
  const AddLoanSheet({super.key});

  @override
  ConsumerState<AddLoanSheet> createState() => _AddLoanSheetState();
}

class _AddLoanSheetState extends ConsumerState<AddLoanSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  String _type = 'lent';
  final DateTime _startDate = DateTime.now();
  DateTime? _dueDate;

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDueDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _dueDate = picked);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final now = DateTime.now();
    final currency = ref.read(selectedCurrencyProvider);
    final minor = (double.parse(_amountController.text.trim()) * 100).round();

    try {
      await ref.read(loanControllerProvider).addLoan(
        LoansCompanion.insert(
          personName: _nameController.text.trim(),
          type: _type,
          principalMinor: minor,
          currency: Value(currency.code),
          startDate: _startDate,
          dueDate: Value(_dueDate),
          note: Value(
            _noteController.text.trim().isEmpty
                ? null
                : _noteController.text.trim(),
          ),
          status: const Value('active'),
          createdAt: now,
          updatedAt: now,
        ),
      );

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not add loan: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final m3e = M3ETheme.of(context);
    final currency = ref.watch(selectedCurrencyProvider);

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
                const SheetHandle(),
                const SizedBox(height: 18),
                Row(
                  children: [
                    ScallopBadge(
                      icon: Icons.add_rounded,
                      accent: scheme.primary,
                      size: 44,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Add loan',
                            style:
                            m3e.typography.emphasized.titleLarge.copyWith(
                              color: scheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Record a loan you gave or received',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                _FieldLabel(label: 'Direction'),
                const SizedBox(height: 8),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(
                      value: 'lent',
                      label: Text('I lent'),
                      icon: Icon(Icons.volunteer_activism_outlined, size: 16),
                    ),
                    ButtonSegment(
                      value: 'borrowed',
                      label: Text('I borrowed'),
                      icon: Icon(Icons.request_quote_outlined, size: 16),
                    ),
                  ],
                  selected: {_type},
                  onSelectionChanged: (v) =>
                      setState(() => _type = v.first),
                ),
                const SizedBox(height: 20),
                _FieldLabel(label: 'Details'),
                const SizedBox(height: 8),
                _PillField(
                  controller: _nameController,
                  label: 'Person name',
                  hint: 'e.g. Sita, Ramesh',
                  icon: Icons.person_outline_rounded,
                  validator: (v) => v == null || v.trim().isEmpty
                      ? 'Enter a name'
                      : null,
                ),
                const SizedBox(height: 10),
                _PillField(
                  controller: _amountController,
                  label: 'Amount (${currency.code})',
                  hint: '0.00',
                  icon: Icons.payments_outlined,
                  prefix: moneySymbol(currency),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  validator: (v) {
                    final parsed = double.tryParse(v ?? '');
                    return parsed == null || parsed <= 0
                        ? 'Enter a valid amount'
                        : null;
                  },
                ),
                const SizedBox(height: 10),
                _DateTile(
                  label: _dueDate == null
                      ? 'Set due date (optional)'
                      : 'Due ${_formatDate(_dueDate!)}',
                  onTap: _pickDueDate,
                ),
                const SizedBox(height: 20),
                _FieldLabel(label: 'Note', subtitle: 'Optional'),
                const SizedBox(height: 8),
                _PillField(
                  controller: _noteController,
                  label: 'Note',
                  hint: 'Add a short note',
                  icon: Icons.notes_rounded,
                  maxLines: 2,
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _save,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text(
                      'Save loan',
                      style: TextStyle(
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

  String _formatDate(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year}';
  }
}

class _FieldLabel extends StatelessWidget {
  final String label;
  final String? subtitle;

  const _FieldLabel({required this.label, this.subtitle});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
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
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PillField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final String? prefix;
  final int maxLines;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;

  const _PillField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    this.prefix,
    this.maxLines = 1,
    this.keyboardType,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    OutlineInputBorder border([BorderSide side = BorderSide.none]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: side,
        );

    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      validator: validator,
      style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon),
        prefixText: prefix,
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
        focusedErrorBorder:
        border(BorderSide(color: scheme.error, width: 2)),
      ),
    );
  }
}

class _DateTile extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _DateTile({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Material(
      color: scheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Row(
            children: [
              Icon(
                Icons.calendar_month_rounded,
                color: scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurface,
                  ),
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: scheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}