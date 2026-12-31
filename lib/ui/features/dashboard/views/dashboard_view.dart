import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_key.dart';
import '../../../core/widgets/app_toast.dart';
import '../view_models/dashboard_view_model.dart';

class DashboardView extends StatelessWidget {
  const DashboardView({
    super.key,
    required this.viewModel,
    required this.onOpenCheckin,
    required this.onOpenSettings,
  });

  final DashboardViewModel viewModel;
  final VoidCallback onOpenCheckin;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final stats = viewModel.stats;
        final cs = Theme.of(context).colorScheme;
        final isDark = Theme.of(context).brightness == Brightness.dark;

        return SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Dashboard',
                              style: Theme.of(context).textTheme.headlineSmall
                                  ?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.4,
                                  ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              viewModel.todayLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(color: cs.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      _StatusBadge(
                        todayPassed: stats.todayPassed,
                        waiting: stats.isWaitingTodayCheckIn,
                        isDark: isDark,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Clean streak card
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Streak',
                            style: Theme.of(context).textTheme.labelLarge
                                ?.copyWith(color: cs.onSurfaceVariant),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 180),
                                child: Text(
                                  '${stats.currentStreak}',
                                  key: ValueKey<int>(stats.currentStreak),
                                  style: TextStyle(
                                    fontSize: 52,
                                    fontWeight: FontWeight.w700,
                                    height: 1.0,
                                    letterSpacing: -1.5,
                                    color: stats.todayPassed
                                        ? cs.primary
                                        : stats.isWaitingTodayCheckIn
                                        ? AppTheme.streakAmber
                                        : cs.onSurface,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  'hari berturut-turut',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.titleSmall
                                      ?.copyWith(color: cs.onSurfaceVariant),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          SizedBox(
                            width: double.infinity,
                            child: stats.todayPassed
                                ? OutlinedButton.icon(
                                    onPressed: () => _toggle(context),
                                    style: OutlinedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 13,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    icon: const Icon(
                                      Icons.check_circle_rounded,
                                      size: 18,
                                    ),
                                    label: const Text('Batal tandai'),
                                  )
                                : FilledButton.icon(
                                    onPressed: () => _toggle(context),
                                    style: FilledButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 13,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    icon: const Icon(
                                      Icons.check_rounded,
                                      size: 18,
                                    ),
                                    label: const Text('Tandai hari ini'),
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Compact 7-day calendar strip
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 12, 16),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Text(
                                '7 hari terakhir',
                                style: Theme.of(context).textTheme.titleSmall
                                    ?.copyWith(fontWeight: FontWeight.w600),
                              ),
                              const Spacer(),
                              TextButton(
                                onPressed: onOpenCheckin,
                                style: TextButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                  ),
                                ),
                                child: const Text('Kalender'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: stats.last7Days.map((item) {
                              final date = DateKey.parse(item.dateKey);
                              final dayLetter =
                                  DateKey.weekdaysShort[date.weekday - 1]
                                      .substring(0, 1);
                              return Expanded(
                                child: _DayCell(
                                  letter: dayLetter,
                                  number: date.day,
                                  isPassed: item.isPassed,
                                  isToday: item.isToday,
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Minimal 3-stat summary row
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: IntrinsicHeight(
                        child: Row(
                          children: [
                            Expanded(
                              child: _StatColumn(
                                label: 'Rekor',
                                value: '${stats.bestStreak}',
                              ),
                            ),
                            VerticalDivider(
                              width: 1,
                              color: cs.outlineVariant,
                            ),
                            Expanded(
                              child: _StatColumn(
                                label: 'Bulan ini',
                                value: '${stats.thisMonthDays}',
                              ),
                            ),
                            VerticalDivider(
                              width: 1,
                              color: cs.outlineVariant,
                            ),
                            Expanded(
                              child: _StatColumn(
                                label: 'Total',
                                value: '${stats.totalDays}',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Compact reminder row
                  Card(
                    child: ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 2,
                      ),
                      leading: Icon(
                        viewModel.reminderEnabled
                            ? Icons.notifications_active_outlined
                            : Icons.notifications_off_outlined,
                        color: viewModel.reminderEnabled
                            ? cs.primary
                            : cs.onSurfaceVariant,
                      ),
                      title: const Text(
                        'Pengingat',
                        style: TextStyle(fontWeight: FontWeight.w500),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            viewModel.reminderEnabled
                                ? viewModel.reminderTimeLabel
                                : 'Mati',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: viewModel.reminderEnabled
                                  ? cs.primary
                                  : cs.onSurfaceVariant,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: cs.onSurfaceVariant,
                          ),
                        ],
                      ),
                      onTap: onOpenSettings,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _toggle(BuildContext context) async {
    HapticFeedback.lightImpact();
    final nowPassed = await viewModel.toggleToday();
    if (!context.mounted) return;
    AppToast.show(
      context,
      nowPassed ? 'Hari ini ditandai' : 'Tanda dibatalkan',
      actionLabel: nowPassed ? null : 'Urungkan',
      onAction: nowPassed ? null : () => viewModel.toggleToday(),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({
    required this.todayPassed,
    required this.waiting,
    required this.isDark,
  });

  final bool todayPassed;
  final bool waiting;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final Color bg;
    final Color fg;
    final String label;

    if (todayPassed) {
      bg = cs.primaryContainer;
      fg = cs.onPrimaryContainer;
      label = 'Selesai';
    } else if (waiting) {
      bg = isDark ? const Color(0xFF3E2D0B) : const Color(0xFFFEF3C7);
      fg = isDark ? const Color(0xFFFDD663) : const Color(0xFF92400E);
      label = 'Menunggu';
    } else {
      bg = cs.surfaceContainerHighest;
      fg = cs.onSurfaceVariant;
      label = 'Belum';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        maxLines: 1,
        softWrap: false,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.letter,
    required this.number,
    required this.isPassed,
    required this.isToday,
  });

  final String letter;
  final int number;
  final bool isPassed;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          letter,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
            color: isToday ? cs.primary : cs.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 6),
        AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: isPassed ? cs.primary : Colors.transparent,
            shape: BoxShape.circle,
            border: isToday && !isPassed
                ? Border.all(color: cs.primary, width: 1.8)
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            '$number',
            style: TextStyle(
              fontSize: 13,
              fontWeight: isPassed || isToday
                  ? FontWeight.w700
                  : FontWeight.w500,
              color: isPassed
                  ? cs.onPrimary
                  : isToday
                  ? cs.primary
                  : cs.onSurface,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}

class _StatColumn extends StatelessWidget {
  const _StatColumn({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          maxLines: 1,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
        ),
      ],
    );
  }
}
