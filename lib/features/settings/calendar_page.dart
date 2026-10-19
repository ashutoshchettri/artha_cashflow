import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/calendar/calendar_system.dart';
import '../../core/calendar/nepali_date.dart';
import '../../core/widgets/app_app_bar.dart';
import '../../providers/calendar_provider.dart';

/// Scalloped "cookie" shape used for badges (Material 3 Expressive look).
const _scallop = StarBorder(
  points: 8,
  innerRadiusRatio: 0.88,
  pointRounding: 0.5,
  valleyRounding: 0.5,
);

class CalendarPage extends ConsumerWidget {
  const CalendarPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final muted = scheme.onSurfaceVariant;

    final selected = ref
        .watch(calendarSystemProvider)
        .when(
      data: (system) => system,
      loading: () => CalendarSystem.english,
      error: (_, _) => CalendarSystem.english,
    );

    Future<void> select(CalendarSystem system) async {
      if (system == selected) return;
      await ref.read(calendarSystemProvider.notifier).setCalendarSystem(system);
    }

    final today = DateTime.now();
    final systems = CalendarSystem.values;

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: const AppAppBar(title: 'Calendar'),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            // ── Headline ────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Mark your days.',
                    style: theme.textTheme.displaySmall?.copyWith(
                      color: scheme.primary,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -1,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Choose how dates appear across Artha.',
                    style: theme.textTheme.bodyLarge?.copyWith(color: muted),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // ── Live "Today" preview ────────────────────────────────────
            _TodayCard(today: today, system: selected),

            const SizedBox(height: 28),

            // ── Options ─────────────────────────────────────────────────
            const _SectionLabel(title: 'Date format'),
            const SizedBox(height: 10),
            for (int i = 0; i < systems.length; i++) ...[
              _CalendarOptionTile(
                icon: systems[i] == CalendarSystem.nepali
                    ? Icons.event_note_rounded
                    : Icons.calendar_month_rounded,
                title: systems[i].label,
                subtitle: systems[i].description,
                selected: selected == systems[i],
                borderRadius: _groupRadius(i, systems.length),
                onTap: () => select(systems[i]),
              ),
              if (i != systems.length - 1) const SizedBox(height: 3),
            ],
          ],
        ),
      ),
    );
  }
}

/// Large outer corners on the first/last row, small ones in between.
BorderRadius _groupRadius(int index, int count) {
  const outer = Radius.circular(28);
  const inner = Radius.circular(8);
  final isFirst = index == 0;
  final isLast = index == count - 1;

  return BorderRadius.only(
    topLeft: isFirst ? outer : inner,
    topRight: isFirst ? outer : inner,
    bottomLeft: isLast ? outer : inner,
    bottomRight: isLast ? outer : inner,
  );
}

class _SectionLabel extends StatelessWidget {
  final String title;

  const _SectionLabel({required this.title});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final m3e = M3ETheme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: m3e.typography.emphasized.titleSmall.copyWith(
          color: scheme.primary,
        ),
      ),
    );
  }
}

class _TodayCard extends StatelessWidget {
  final DateTime today;
  final CalendarSystem system;

  const _TodayCard({required this.today, required this.system});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final m3e = M3ETheme.of(context);
    final onContainer = scheme.onTertiaryContainer;
    final isNepali = system == CalendarSystem.nepali;

    return M3ECard(
      variant: M3ECardVariant.filled,
      color: scheme.tertiaryContainer,
      expanded: true,
      borderRadius: const BorderRadius.all(Radius.circular(36)),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Today',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: onContainer.withValues(alpha: 0.8),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      DateFormat('EEEE').format(today),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: m3e.typography.emphasized.headlineSmall.copyWith(
                        color: onContainer,
                        fontSize: 30,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      DateFormat('MMMM d, yyyy').format(today),
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: onContainer.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 92,
                height: 92,
                decoration: ShapeDecoration(
                  color: scheme.tertiary,
                  shape: _scallop,
                ),
                alignment: Alignment.center,
                child: Text(
                  DateFormat('d').format(today),
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: scheme.onTertiary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          // The Nepali date slides in when that system is selected.
          AnimatedSize(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topLeft,
            child: isNepali
                ? Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: onContainer.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.event_note_rounded,
                      size: 16,
                      color: onContainer,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        formatBsDate(today),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: m3e.typography.emphasized.labelLarge
                            .copyWith(color: onContainer),
                      ),
                    ),
                  ],
                ),
              ),
            )
                : const SizedBox(width: double.infinity),
          ),
          const SizedBox(height: 14),
          Text(
            isNepali
                ? 'Transaction dates are shown in both calendars.'
                : 'Transaction dates are shown in the Gregorian calendar only.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: onContainer.withValues(alpha: 0.78),
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _CalendarOptionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final BorderRadius borderRadius;
  final VoidCallback onTap;

  const _CalendarOptionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.borderRadius,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final bg = selected ? scheme.primaryContainer : scheme.surfaceContainerHigh;
    final fg = selected ? scheme.onPrimaryContainer : scheme.onSurface;
    final fgMuted = selected
        ? scheme.onPrimaryContainer.withValues(alpha: 0.78)
        : scheme.onSurfaceVariant;

    return Semantics(
      button: true,
      selected: selected,
      label: title,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(color: bg, borderRadius: borderRadius),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: borderRadius,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    width: 46,
                    height: 46,
                    decoration: ShapeDecoration(
                      color: selected
                          ? scheme.primary
                          : scheme.primary.withValues(
                        alpha: isDark ? 0.24 : 0.14,
                      ),
                      shape: _scallop,
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      icon,
                      size: 21,
                      color: selected ? scheme.onPrimary : scheme.primary,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: fg,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: fgMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  _SelectionIndicator(selected: selected),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SelectionIndicator extends StatelessWidget {
  final bool selected;

  const _SelectionIndicator({required this.selected});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? scheme.primary : Colors.transparent,
        border: Border.all(
          color: selected
              ? scheme.primary
              : scheme.onSurfaceVariant.withValues(alpha: 0.5),
          width: 2,
        ),
      ),
      child: selected
          ? Icon(Icons.check_rounded, size: 15, color: scheme.onPrimary)
          : null,
    );
  }
}