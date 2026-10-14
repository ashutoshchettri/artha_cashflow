import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/calendar/calendar_system.dart';
import '../../core/calendar/nepali_date.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_app_bar.dart';
import '../../providers/calendar_provider.dart';

class CalendarPage extends ConsumerWidget {
  const CalendarPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final surface = isDark ? scheme.surface : AppColors.neutral;
    final card = isDark ? scheme.surfaceContainerHigh : Colors.white;
    final ink = scheme.onSurface;
    final muted = scheme.onSurfaceVariant;
    final primary = scheme.primary;

    final selected = ref.watch(calendarSystemProvider).when(
          data: (system) => system,
          loading: () => CalendarSystem.english,
          error: (_, _) => CalendarSystem.english,
        );

    Future<void> select(CalendarSystem system) async {
      if (system == selected) return;
      await ref.read(calendarSystemProvider.notifier).setCalendarSystem(system);
    }

    final today = DateTime.now();

    return Scaffold(
      backgroundColor: surface,
      appBar: const AppAppBar(title: 'Calendar'),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            _SectionLabel(title: 'Date format', color: primary),
            _Card(
              card: card,
              isDark: isDark,
              child: Column(
                children: [
                  for (final system in CalendarSystem.values)
                    _CalendarOptionTile(
                      icon: system == CalendarSystem.nepali
                          ? Icons.event_note_rounded
                          : Icons.calendar_month_rounded,
                      title: system.label,
                      subtitle: system.description,
                      selected: selected == system,
                      ink: ink,
                      muted: muted,
                      primary: primary,
                      isDark: isDark,
                      onTap: () => select(system),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            _SectionLabel(title: 'Preview', color: primary),
            _Card(
              card: card,
              isDark: isDark,
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Today',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                        color: muted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      DateFormat('EEEE, MMMM d, yyyy').format(today),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: ink,
                      ),
                    ),
                    if (selected == CalendarSystem.nepali) ...[
                      const SizedBox(height: 4),
                      Text(
                        formatBsDate(today),
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: primary,
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Text(
                      selected == CalendarSystem.nepali
                          ? 'Transaction dates are shown in both calendars.'
                          : 'Transaction dates are shown in the Gregorian '
                              'calendar only.',
                      style: TextStyle(fontSize: 12.5, color: muted),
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

class _SectionLabel extends StatelessWidget {
  final String title;
  final Color color;

  const _SectionLabel({required this.title, required this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 10),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final Widget child;
  final Color card;
  final bool isDark;

  const _Card({
    required this.child,
    required this.card,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(20),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

class _CalendarOptionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final Color ink;
  final Color muted;
  final Color primary;
  final bool isDark;
  final VoidCallback onTap;

  const _CalendarOptionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.ink,
    required this.muted,
    required this.primary,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? primary.withValues(alpha: isDark ? 0.10 : 0.05)
          : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 14,
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: primary.withValues(
                    alpha: isDark ? 0.20 : 0.10,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: primary,
                  size: 21,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: ink,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _SelectionIndicator(
                selected: selected,
                primary: primary,
                muted: muted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SelectionIndicator extends StatelessWidget {
  final bool selected;
  final Color primary;
  final Color muted;

  const _SelectionIndicator({
    required this.selected,
    required this.primary,
    required this.muted,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? primary : Colors.transparent,
        border: Border.all(
          color: selected ? primary : muted.withValues(alpha: 0.5),
          width: 2,
        ),
      ),
      child: selected
          ? const Icon(
              Icons.check_rounded,
              size: 14,
              color: Colors.white,
            )
          : null,
    );
  }
}
