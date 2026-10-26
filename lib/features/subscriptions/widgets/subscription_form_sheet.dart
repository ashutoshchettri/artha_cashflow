import 'package:drift/drift.dart' show Value;
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/currency/currency.dart';
import '../../../core/currency/exchange_rates.dart';
import '../../../core/database/app_database.dart';
import '../../../core/utils/billing_cycle.dart';
import '../../../core/widgets/installed_app_icon.dart';
import '../../../providers/calendar_provider.dart';
import '../../../providers/category_provider.dart';
import '../../../providers/currency_provider.dart';
import '../../../providers/exchange_rate_provider.dart';
import '../../../providers/financial_source_provider.dart';
import '../../../providers/subscription_controller.dart';
import '../../settings/widgets/expressive_bits.dart';
import '../../transactions/widgets/category_selector_field.dart';
import '../subscription_catalog.dart';
import '../subscription_format.dart';

/// Subscriptions are priced in the currency services bill in.
const _kPriceCurrency = 'USD';

/// Adds a new subscription, or edits [subscription] when one is given.
class SubscriptionFormSheet extends ConsumerStatefulWidget {
  final Subscription? subscription;

  const SubscriptionFormSheet({super.key, this.subscription});

  @override
  ConsumerState<SubscriptionFormSheet> createState() =>
      _SubscriptionFormSheetState();
}

class _SubscriptionFormSheetState
    extends ConsumerState<SubscriptionFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  final _rateController = TextEditingController();

  BillingCycle _cycle = BillingCycle.monthly;
  String _iconKey = 'other';
  late DateTime _billingDate;
  int? _categoryId;
  int? _sourceId;
  bool _alreadyPaid = false;
  bool _isSaving = false;

  /// Set when editing a subscription saved in another currency before
  /// prices were kept in dollars; its old amount can't be reused as-is.
  String? _legacyCurrency;

  Subscription? get _editing => widget.subscription;

  bool get _isEditing => _editing != null;

  /// A paid one-time purchase has no schedule left to edit.
  bool get _scheduleLocked => _editing?.status == 'completed';

  @override
  void initState() {
    super.initState();

    final existing = _editing;
    final today = DateTime.now();
    _billingDate = DateTime(today.year, today.month, today.day);

    if (existing != null) {
      _nameController.text = existing.name;
      if (existing.currency == _kPriceCurrency) {
        _amountController.text =
            (existing.amountMinor / 100).toStringAsFixed(2);
      } else {
        _legacyCurrency = existing.currency;
      }
      _noteController.text = existing.note ?? '';
      _cycle = BillingCycleX.fromString(existing.billingCycle);
      _iconKey = existing.iconKey ?? 'other';
      _billingDate = existing.nextBillingDate ?? existing.startDate;
      _categoryId = existing.categoryId;
      _sourceId = existing.financialSourceId;
    }

    // Live preview of the converted price as the amount is typed.
    _amountController.addListener(_onAmountChanged);
    _prefillRate(ref.read(exchangeRatesProvider).value);
  }

  void _onAmountChanged() => setState(() {});

  /// Rate for an "already paid" charge: today's exact rate while the
  /// prefilled (rounded) value is untouched, else what the user typed.
  double? get _paidRate {
    final local = ref.read(selectedCurrencyProvider).code;
    final today = ref.read(exchangeRatesProvider).value?.rate(
      _kPriceCurrency,
      local,
    );
    if (today != null && _rateController.text == formatRate(today)) {
      return today;
    }
    return parseRate(_rateController.text);
  }

  /// Fills the rate field with today's rate unless the user typed one.
  void _prefillRate(ExchangeRates? rates) {
    if (_rateController.text.isNotEmpty || rates == null) return;

    final local = ref.read(selectedCurrencyProvider).code;
    final rate = rates.rate(_kPriceCurrency, local);
    if (rate != null) _rateController.text = formatRate(rate);
  }

  @override
  void dispose() {
    _amountController.removeListener(_onAmountChanged);
    _nameController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    _rateController.dispose();
    super.dispose();
  }

  void _applyPreset(SubscriptionPreset preset) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _nameController.text = preset.name;
      _iconKey = preset.iconKey;
      _cycle = preset.cycle;
    });
  }

  Future<void> _pickDate() async {
    FocusManager.instance.primaryFocus?.unfocus();

    final picked = await showDatePicker(
      context: context,
      initialDate: _billingDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _billingDate = picked);
    }
  }

  bool get _dateIsPastOrToday => daysUntil(_billingDate) <= 0;

  int? _parseAmount(String value) {
    final cleaned = value.trim().replaceAll(',', '');
    final parsed = double.tryParse(cleaned);
    if (parsed == null || parsed <= 0) return null;
    return (parsed * 100).round();
  }

  String? _trimmedOrNull(TextEditingController controller) {
    final text = controller.text.trim();
    return text.isEmpty ? null : text;
  }

  Future<void> _save() async {
    if (_isSaving) return;
    if (!_formKey.currentState!.validate()) return;

    final amount = _parseAmount(_amountController.text)!;

    setState(() => _isSaving = true);

    final controller = ref.read(subscriptionControllerProvider);
    final now = DateTime.now();

    try {
      final existing = _editing;

      if (existing != null) {
        await controller.updateSubscription(
          existing
              .copyWith(
            name: _nameController.text.trim(),
            iconKey: Value(_iconKey),
            amountMinor: amount,
            currency: _kPriceCurrency,
            billingCycle: _cycle.key,
            nextBillingDate: _scheduleLocked
                ? Value(existing.nextBillingDate)
                : Value(_billingDate),
            categoryId: Value(_categoryId),
            financialSourceId: Value(_sourceId),
            note: Value(_trimmedOrNull(_noteController)),
            updatedAt: now,
          )
              .toCompanion(true),
        );
      } else {
        final id = await controller.addSubscription(
          SubscriptionsCompanion.insert(
            name: _nameController.text.trim(),
            iconKey: Value(_iconKey),
            amountMinor: amount,
            currency: const Value(_kPriceCurrency),
            billingCycle: Value(_cycle.key),
            startDate: _billingDate,
            nextBillingDate: Value(_billingDate),
            categoryId: Value(_categoryId),
            financialSourceId: Value(_sourceId),
            note: Value(_trimmedOrNull(_noteController)),
            status: const Value('active'),
            createdAt: now,
            updatedAt: now,
          ),
        );

        if (_alreadyPaid && _dateIsPastOrToday) {
          await controller.recordPayment(
            subscriptionId: id,
            amountMinor: amount,
            paymentDate: _billingDate,
            exchangeRate: _paidRate ?? 1,
          );
        }
      }

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      _showError('Could not save subscription: $e');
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

  String get _dateLabel {
    if (!_cycle.isRecurring) return 'Purchase date';
    return _isEditing ? 'Next billing date' : 'First billing date';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final m3e = M3ETheme.of(context);
    final currency = ref.watch(selectedCurrencyProvider);
    final priceCurrency = currencyFromCode(_kPriceCurrency);
    final needsConversion = currency.code != _kPriceCurrency;
    final ratesAsync = ref.watch(exchangeRatesProvider);
    ref.listen(
      exchangeRatesProvider,
          (_, next) => _prefillRate(next.value),
    );
    final showBs = ref.watch(showBsDatesProvider);
    final categories = ref.watch(expenseCategoriesProvider).value ?? const [];
    final sources = ref.watch(activeFinancialSourcesProvider).value ?? const [];

    final media = MediaQuery.of(context);
    final keyboard = media.viewInsets.bottom;
    final safeBottom = media.padding.bottom;
    final maxHeight = media.size.height * 0.92;

    final recurring = _cycle.isRecurring;
    final accent = recurring ? scheme.primary : scheme.tertiary;
    final onAccent = recurring ? scheme.onPrimary : scheme.onTertiary;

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
                            key: ValueKey('$_iconKey-$recurring'),
                            icon: subscriptionIcon(_iconKey),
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
                                _isEditing
                                    ? 'Edit subscription'
                                    : 'Add subscription',
                                style: m3e.typography.emphasized.titleLarge
                                    .copyWith(color: scheme.onSurface),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                recurring
                                    ? 'A service you pay for regularly.'
                                    : 'A single purchase or lifetime plan.',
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
                      if (!_isEditing) ...[
                        const _FieldLabel(
                          label: 'Popular services',
                          subtitle: 'Tap to fill in',
                        ),
                        const SizedBox(height: 10),
                        _PresetStrip(onSelected: _applyPreset),
                        const SizedBox(height: 22),
                      ],
                      if (!_scheduleLocked) ...[
                        const _FieldLabel(label: 'Billing'),
                        const SizedBox(height: 10),
                        _KindSwitcher(
                          recurring: recurring,
                          onChanged: (value) {
                            FocusManager.instance.primaryFocus?.unfocus();
                            setState(() {
                              _cycle = value
                                  ? BillingCycle.monthly
                                  : BillingCycle.once;
                            });
                          },
                        ),
                        if (recurring) ...[
                          const SizedBox(height: 10),
                          _CycleChips(
                            value: _cycle,
                            onChanged: (cycle) =>
                                setState(() => _cycle = cycle),
                          ),
                        ],
                        const SizedBox(height: 22),
                      ],
                      const _FieldLabel(label: 'Details'),
                      const SizedBox(height: 10),
                      _PillField(
                        controller: _nameController,
                        label: 'Service name',
                        hint: 'e.g. Netflix, Claude Pro',
                        icon: Icons.label_outline_rounded,
                        textInputAction: TextInputAction.next,
                        validator: (v) => v == null || v.trim().isEmpty
                            ? 'Enter a name'
                            : null,
                      ),
                      const SizedBox(height: 10),
                      _PillField(
                        controller: _amountController,
                        label: recurring
                            ? 'Price per charge ($_kPriceCurrency)'
                            : 'Price ($_kPriceCurrency)',
                        hint: '0.00',
                        icon: Icons.attach_money_rounded,
                        prefix: moneySymbol(priceCurrency),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        validator: (v) => _parseAmount(v ?? '') == null
                            ? 'Enter a valid amount'
                            : null,
                      ),
                      if (_legacyCurrency != null) ...[
                        const SizedBox(height: 8),
                        _Hint(
                          icon: Icons.info_outline_rounded,
                          text: 'This was saved in $_legacyCurrency before '
                              'prices were kept in dollars. Enter the price '
                              'in US dollars.',
                          warning: true,
                        ),
                      ],
                      if (needsConversion) ...[
                        const SizedBox(height: 8),
                        _ConversionHint(
                          amountMinor: _parseAmount(_amountController.text),
                          ratesAsync: ratesAsync,
                          from: _kPriceCurrency,
                          to: currency,
                        ),
                      ],
                      if (!_scheduleLocked) ...[
                        const SizedBox(height: 10),
                        _DateTile(
                          label: _dateLabel,
                          value: formatSubscriptionDate(
                            _billingDate,
                            showBs: showBs,
                          ),
                          onTap: _pickDate,
                        ),
                      ],
                      if (!_isEditing && _dateIsPastOrToday) ...[
                        const SizedBox(height: 10),
                        _PaidSwitch(
                          value: _alreadyPaid,
                          recurring: recurring,
                          onChanged: (v) => setState(() => _alreadyPaid = v),
                        ),
                        if (_alreadyPaid && needsConversion) ...[
                          const SizedBox(height: 10),
                          _PillField(
                            controller: _rateController,
                            label: 'Rate charged '
                                '(${currency.code} per $_kPriceCurrency)',
                            hint: 'e.g. 152.24',
                            icon: Icons.currency_exchange_rounded,
                            keyboardType:
                            const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            validator: (v) => parseRate(v ?? '') == null
                                ? 'Enter the exchange rate'
                                : null,
                          ),
                        ],
                      ],
                      const SizedBox(height: 22),
                      const _FieldLabel(label: 'Icon'),
                      const SizedBox(height: 10),
                      _IconPicker(
                        value: _iconKey,
                        accent: accent,
                        onChanged: (key) => setState(() => _iconKey = key),
                      ),
                      const SizedBox(height: 22),
                      const _FieldLabel(
                        label: 'Expense category',
                        subtitle: 'Optional',
                      ),
                      const SizedBox(height: 10),
                      CategorySelectorField(
                        categories: categories,
                        selectedCategoryId: _categoryId,
                        onCategorySelected: (id) =>
                            setState(() => _categoryId = id),
                      ),
                      if (sources.isNotEmpty) ...[
                        const SizedBox(height: 22),
                        const _FieldLabel(
                          label: 'Paid from',
                          subtitle: 'Optional',
                        ),
                        const SizedBox(height: 10),
                        _SourceChips(
                          sources: sources,
                          selectedId: _sourceId,
                          onChanged: (id) => setState(() => _sourceId = id),
                        ),
                      ],
                      const SizedBox(height: 22),
                      const _FieldLabel(label: 'Note', subtitle: 'Optional'),
                      const SizedBox(height: 10),
                      _PillField(
                        controller: _noteController,
                        label: 'Note',
                        hint: 'Plan, account email, shared with…',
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
                        : Text(
                      _isEditing ? 'Save changes' : 'Save subscription',
                      style: const TextStyle(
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

class _PresetStrip extends StatelessWidget {
  final ValueChanged<SubscriptionPreset> onSelected;

  const _PresetStrip({required this.onSelected});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: kSubscriptionPresets.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final preset = kSubscriptionPresets[index];

          return Material(
            color: scheme.surfaceContainerHigh,
            shape: const StadiumBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => onSelected(preset),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      subscriptionIcon(preset.iconKey),
                      size: 18,
                      color: scheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      preset.name,
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Two-option pill with a thumb that slides between "Recurring" and
/// "One-time".
class _KindSwitcher extends StatelessWidget {
  final bool recurring;
  final ValueChanged<bool> onChanged;

  const _KindSwitcher({required this.recurring, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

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
                alignment: recurring
                    ? Alignment.centerLeft
                    : Alignment.centerRight,
                child: FractionallySizedBox(
                  widthFactor: 0.5,
                  heightFactor: 1,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 280),
                    curve: Curves.easeOutCubic,
                    decoration: BoxDecoration(
                      color: recurring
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
                    child: _KindSegment(
                      label: 'Recurring',
                      icon: Icons.autorenew_rounded,
                      selected: recurring,
                      selectedColor: scheme.onPrimaryContainer,
                      onTap: () => onChanged(true),
                    ),
                  ),
                  Expanded(
                    child: _KindSegment(
                      label: 'One-time',
                      icon: Icons.shopping_bag_outlined,
                      selected: !recurring,
                      selectedColor: scheme.onTertiaryContainer,
                      onTap: () => onChanged(false),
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

class _KindSegment extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final Color selectedColor;
  final VoidCallback onTap;

  const _KindSegment({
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

class _CycleChips extends StatelessWidget {
  final BillingCycle value;
  final ValueChanged<BillingCycle> onChanged;

  const _CycleChips({required this.value, required this.onChanged});

  static const _cycles = [
    BillingCycle.weekly,
    BillingCycle.monthly,
    BillingCycle.quarterly,
    BillingCycle.yearly,
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final cycle in _cycles)
          _SelectChip(
            label: cycle.label,
            selected: cycle == value,
            onTap: () => onChanged(cycle),
            selectedColor: scheme.primaryContainer,
            onSelectedColor: scheme.onPrimaryContainer,
            textStyle: theme.textTheme.labelLarge,
          ),
      ],
    );
  }
}

class _SelectChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color selectedColor;
  final Color onSelectedColor;
  final TextStyle? textStyle;
  final Widget? leading;

  const _SelectChip({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.selectedColor,
    required this.onSelectedColor,
    this.textStyle,
    this.leading,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fg = selected ? onSelectedColor : scheme.onSurfaceVariant;

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        height: 44,
        decoration: BoxDecoration(
          color: selected ? selectedColor : scheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(999),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (leading != null) ...[
                    leading!,
                    const SizedBox(width: 8),
                  ] else if (selected) ...[
                    Icon(Icons.check_rounded, size: 18, color: fg),
                    const SizedBox(width: 6),
                  ],
                  Text(
                    label,
                    style: textStyle?.copyWith(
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
    );
  }
}

class _IconPicker extends StatelessWidget {
  final String value;
  final Color accent;
  final ValueChanged<String> onChanged;

  const _IconPicker({
    required this.value,
    required this.accent,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final entries = kSubscriptionIcons.entries.toList();

    return SizedBox(
      height: 52,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: entries.length,
        separatorBuilder: (_, _) => const SizedBox(width: 6),
        itemBuilder: (context, index) {
          final entry = entries[index];
          final selected = entry.key == value;

          return Semantics(
            button: true,
            selected: selected,
            label: '${entry.key} icon',
            child: Material(
              color: selected ? accent : scheme.surfaceContainerHigh,
              shape: kScallop,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => onChanged(entry.key),
                child: SizedBox(
                  width: 52,
                  height: 52,
                  child: Icon(
                    entry.value,
                    size: 22,
                    color: selected
                        ? (accent == scheme.primary
                        ? scheme.onPrimary
                        : scheme.onTertiary)
                        : scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SourceChips extends StatelessWidget {
  final List<FinancialSource> sources;
  final int? selectedId;
  final ValueChanged<int?> onChanged;

  const _SourceChips({
    required this.sources,
    required this.selectedId,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    Widget sourceIcon(FinancialSource source, Color color) {
      final fallback = Icon(
        switch (source.type) {
          'bank' => Icons.account_balance_rounded,
          'wallet' => Icons.account_balance_wallet_rounded,
          'cash' => Icons.payments_rounded,
          _ => Icons.account_balance_outlined,
        },
        size: 18,
        color: color,
      );

      const prefix = 'app://';
      final logo = source.logoPath;
      if (logo == null || !logo.startsWith(prefix)) return fallback;

      return InstalledAppIcon(
        packageName: logo.substring(prefix.length),
        size: 20,
        borderRadius: BorderRadius.circular(6),
        fallback: fallback,
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _SelectChip(
          label: 'Not set',
          selected: selectedId == null,
          onTap: () => onChanged(null),
          selectedColor: scheme.primaryContainer,
          onSelectedColor: scheme.onPrimaryContainer,
          textStyle: theme.textTheme.labelLarge,
        ),
        for (final source in sources)
          _SelectChip(
            label: source.name,
            selected: source.id == selectedId,
            onTap: () => onChanged(source.id),
            selectedColor: scheme.primaryContainer,
            onSelectedColor: scheme.onPrimaryContainer,
            textStyle: theme.textTheme.labelLarge,
            leading: sourceIcon(
              source,
              source.id == selectedId
                  ? scheme.onPrimaryContainer
                  : scheme.onSurfaceVariant,
            ),
          ),
      ],
    );
  }
}

class _PaidSwitch extends StatelessWidget {
  final bool value;
  final bool recurring;
  final ValueChanged<bool> onChanged;

  const _PaidSwitch({
    required this.value,
    required this.recurring,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Material(
      color: scheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      clipBehavior: Clip.antiAlias,
      child: SwitchListTile(
        value: value,
        onChanged: onChanged,
        contentPadding: const EdgeInsets.fromLTRB(16, 4, 12, 4),
        title: Text(
          recurring ? 'Already paid this period' : 'Already paid',
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          'Adds the expense to your transactions',
          style: theme.textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

class _Hint extends StatelessWidget {
  final IconData icon;
  final String text;
  final bool warning;

  const _Hint({required this.icon, required this.text, this.warning = false});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = warning ? scheme.error : scheme.onSurfaceVariant;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodySmall?.copyWith(
                color: color,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// "≈ NPR 2,358.20 at today's rate" under the dollar price.
class _ConversionHint extends StatelessWidget {
  final int? amountMinor;
  final AsyncValue<ExchangeRates?> ratesAsync;
  final String from;
  final Currency to;

  const _ConversionHint({
    required this.amountMinor,
    required this.ratesAsync,
    required this.from,
    required this.to,
  });

  @override
  Widget build(BuildContext context) {
    final rates = ratesAsync.value;
    final rate = rates?.rate(from, to.code);

    if (rate == null) {
      return _Hint(
        icon: Icons.cloud_off_rounded,
        text: ratesAsync.isLoading
            ? 'Fetching today\'s dollar rate…'
            : 'Today\'s dollar rate isn\'t available. Connect to the '
            'internet to see the ${to.code} price.',
      );
    }

    final rateText = rateLabel(from, to, rate);
    final text = amountMinor == null
        ? 'Converted to ${to.code} automatically · $rateText'
        : '≈ ${formatMoney((amountMinor! * rate).round(), to)} '
        'at today\'s rate · $rateText';

    return _Hint(
      icon: Icons.currency_exchange_rounded,
      text: rates!.isStale ? '$text (last saved rate)' : text,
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
  final String value;
  final VoidCallback onTap;

  const _DateTile({
    required this.label,
    required this.value,
    required this.onTap,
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
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Row(
            children: [
              Icon(Icons.calendar_month_rounded, color: scheme.primary),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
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
