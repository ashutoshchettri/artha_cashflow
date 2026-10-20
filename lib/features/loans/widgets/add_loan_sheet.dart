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
  bool _isSaving = false;

  bool get _isLent => _type == 'lent';

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDueDate() async {
    FocusManager.instance.primaryFocus?.unfocus();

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
    if (_isSaving) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    final now = DateTime.now();
    final currency = ref.read(selectedCurrencyProvider);
    final minor = (double.parse(_amountController.text.trim()) * 100).round();

    try {
      await ref
          .read(loanControllerProvider)
          .addLoan(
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
      _showError('Could not add loan: $e');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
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
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final m3e = M3ETheme.of(context);
    final currency = ref.watch(selectedCurrencyProvider);

    final media = MediaQuery.of(context);
    final keyboard = media.viewInsets.bottom;
    final safeBottom = media.padding.bottom;
    final maxHeight = media.size.height * 0.9;

    final accent = _isLent ? scheme.primary : scheme.tertiary;
    final onAccent = _isLent ? scheme.onPrimary : scheme.onTertiary;

    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Header ──────────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SheetHandle(),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          transitionBuilder: (child, animation) =>
                              ScaleTransition(
                                scale: animation,
                                child: FadeTransition(
                                  opacity: animation,
                                  child: child,
                                ),
                              ),
                          child: ScallopBadge(
                            key: ValueKey(_type),
                            icon: _isLent
                                ? Icons.volunteer_activism_outlined
                                : Icons.request_quote_outlined,
                            accent: accent,
                            size: 48,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Add loan',
                                style: m3e.typography.emphasized.titleLarge
                                    .copyWith(color: scheme.onSurface),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _isLent
                                    ? 'Money you gave to someone.'
                                    : 'Money you received from someone.',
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

              // ── Scrollable fields ───────────────────────────────────
              Flexible(
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                  ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _FieldLabel(label: 'Direction'),
                      const SizedBox(height: 10),
                      _DirectionSwitcher(
                        value: _type,
                        onChanged: (value) {
                          if (value == _type) return;
                          FocusManager.instance.primaryFocus?.unfocus();
                          setState(() => _type = value);
                        },
                      ),
                      const SizedBox(height: 22),
                      const _FieldLabel(label: 'Details'),
                      const SizedBox(height: 10),
                      _PillField(
                        controller: _nameController,
                        label: 'Person name',
                        hint: 'e.g. Sita, Ramesh',
                        icon: Icons.person_outline_rounded,
                        textInputAction: TextInputAction.next,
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
                        hasValue: _dueDate != null,
                        onTap: _pickDueDate,
                        onClear: _dueDate == null
                            ? null
                            : () => setState(() => _dueDate = null),
                      ),
                      const SizedBox(height: 22),
                      const _FieldLabel(label: 'Note', subtitle: 'Optional'),
                      const SizedBox(height: 10),
                      _PillField(
                        controller: _noteController,
                        label: 'Note',
                        hint: 'Add a short note',
                        icon: Icons.notes_rounded,
                        maxLines: 2,
                      ),
                    ],
                  ),
                ),
              ),

              // ── Pinned save button ──────────────────────────────────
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
                    onPressed: _isSaving ? null : _save,
                    style: FilledButton.styleFrom(
                      backgroundColor: accent,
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
                      'Save loan',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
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
      padding: const EdgeInsets.symmetric(horizontal: 6),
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

/// Two-option pill with a thumb that slides between "I lent" and
/// "I borrowed".
class _DirectionSwitcher extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;

  const _DirectionSwitcher({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isLent = value == 'lent';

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
                alignment: isLent
                    ? Alignment.centerLeft
                    : Alignment.centerRight,
                child: FractionallySizedBox(
                  widthFactor: 0.5,
                  heightFactor: 1,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 280),
                    curve: Curves.easeOutCubic,
                    decoration: BoxDecoration(
                      color: isLent
                          ? scheme.primaryContainer
                          : scheme.tertiaryContainer,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: _DirectionSegment(
                      label: 'I lent',
                      icon: Icons.volunteer_activism_outlined,
                      selected: isLent,
                      selectedColor: scheme.onPrimaryContainer,
                      onTap: () => onChanged('lent'),
                    ),
                  ),
                  Expanded(
                    child: _DirectionSegment(
                      label: 'I borrowed',
                      icon: Icons.request_quote_outlined,
                      selected: !isLent,
                      selectedColor: scheme.onTertiaryContainer,
                      onTap: () => onChanged('borrowed'),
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

class _DirectionSegment extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final Color selectedColor;
  final VoidCallback onTap;

  const _DirectionSegment({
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
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: color,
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

class _PillField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final String? prefix;
  final int maxLines;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final String? Function(String?)? validator;

  const _PillField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    this.prefix,
    this.maxLines = 1,
    this.keyboardType,
    this.textInputAction,
    this.validator,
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
      keyboardType: keyboardType,
      textInputAction: textInputAction,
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
        focusedErrorBorder: border(BorderSide(color: scheme.error, width: 2)),
      ),
    );
  }
}

class _DateTile extends StatelessWidget {
  final String label;
  final bool hasValue;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  const _DateTile({
    required this.label,
    required this.hasValue,
    required this.onTap,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Material(
      color: scheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.fromLTRB(16, 14, onClear == null ? 16 : 8, 14),
          child: Row(
            children: [
              Icon(
                Icons.calendar_month_rounded,
                color: hasValue ? scheme.primary : scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: hasValue
                        ? scheme.onSurface
                        : scheme.onSurfaceVariant,
                    fontWeight: hasValue ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
              if (onClear != null)
                IconButton(
                  onPressed: onClear,
                  tooltip: 'Clear due date',
                  icon: const Icon(Icons.close_rounded, size: 20),
                )
              else
                Icon(
                  Icons.arrow_forward_rounded,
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