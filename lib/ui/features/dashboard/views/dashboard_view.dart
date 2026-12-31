import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_key.dart';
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
        final colorScheme = Theme.of(context).colorScheme;
        final isDark = Theme.of(context).brightness == Brightness.dark;

        return SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            children: [
              Text(
                'AntiC',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                viewModel.todayLabel,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 20),

              // Hero streak card
              _HeroStreakCard(
                currentStreak: stats.currentStreak,
                todayPassed: stats.todayPassed,
                waitingCheckIn: stats.isWaitingTodayCheckIn,
                isDark: isDark,
                onToggleToday: () async {
                  HapticFeedback.mediumImpact();
                  final nowPassed = await viewModel.toggleToday();
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(
                      SnackBar(
                        content: Text(
                          nowPassed
                              ? 'Mantap! Hari ini sudah ditandai lolos.'
                              : 'Tanda hari ini dibatalkan.',
                        ),
                      ),
                    );
                },
              ),
              const SizedBox(height: 16),

              // 7-day strip card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            '7 Hari Terakhir',
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const Spacer(),
                          TextButton.icon(
                            onPressed: onOpenCheckin,
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            icon: const Icon(
                              Icons.calendar_month_outlined,
                              size: 16,
                            ),
                            label: const Text('Buka Catat'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: stats.last7Days.map((item) {
                          final date = DateKey.parse(item.dateKey);
                          final label = DateKey.weekdaysShort[date.weekday - 1];
                          return _DayPill(
                            dayLabel: label,
                            dayNumber: date.day,
                            isPassed: item.isPassed,
                            isToday: item.isToday,
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Secondary stat cards
              Row(
                children: [
                  Expanded(
                    child: _MetricCard(
                      icon: Icons.emoji_events_rounded,
                      iconColor: AppTheme.streakAmber,
                      label: 'Rekor Terbaik',
                      value: '${stats.bestStreak}',
                      unit: 'hari',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _MetricCard(
                      icon: Icons.date_range_rounded,
                      iconColor: colorScheme.primary,
                      label: 'Bulan Ini',
                      value: '${stats.thisMonthDays}',
                      unit: 'hari',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _MetricCard(
                      icon: Icons.verified_rounded,
                      iconColor: colorScheme.tertiary,
                      label: 'Total Lolos',
                      value: '${stats.totalDays}',
                      unit: 'hari',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Reminder summary shortcut
              Card(
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: onOpenSettings,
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
                            color: viewModel.reminderEnabled
                                ? colorScheme.primaryContainer
                                : colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            viewModel.reminderEnabled
                                ? Icons.notifications_active_rounded
                                : Icons.notifications_off_outlined,
                            color: viewModel.reminderEnabled
                                ? colorScheme.onPrimaryContainer
                                : colorScheme.onSurfaceVariant,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Pengingat Harian',
                                style: Theme.of(context).textTheme.titleSmall
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                viewModel.reminderEnabled
                                    ? 'Aktif setiap hari pukul ${viewModel.reminderTimeLabel}'
                                    : 'Belum aktif — ketuk untuk atur jam & suara',
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _HeroStreakCard extends StatelessWidget {
  const _HeroStreakCard({
    required this.currentStreak,
    required this.todayPassed,
    required this.waitingCheckIn,
    required this.isDark,
    required this.onToggleToday,
  });

  final int currentStreak;
  final bool todayPassed;
  final bool waitingCheckIn;
  final bool isDark;
  final VoidCallback onToggleToday;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    final List<Color> gradientColors;
    final Color foreground;
    final Color muted;
    final IconData statusIcon;
    final String statusText;

    if (todayPassed) {
      gradientColors = isDark
          ? [const Color(0xFF0F4C46), const Color(0xFF115E59)]
          : [const Color(0xFF0F766E), const Color(0xFF0D9488)];
      foreground = Colors.white;
      muted = Colors.white.withValues(alpha: 0.85);
      statusIcon = Icons.check_circle_rounded;
      statusText = 'Hari ini sudah lolos!';
    } else if (waitingCheckIn) {
      gradientColors = isDark
          ? [const Color(0xFF452A06), const Color(0xFF5C3A0B)]
          : [const Color(0xFFFFFBEB), const Color(0xFFFEF3C7)];
      foreground = isDark ? const Color(0xFFFDE68A) : const Color(0xFF78350F);
      muted = foreground.withValues(alpha: 0.8);
      statusIcon = Icons.local_fire_department_rounded;
      statusText = 'Streak aktif — jangan lupa tandai hari ini';
    } else {
      gradientColors = isDark
          ? [const Color(0xFF182523), const Color(0xFF1D2D2A)]
          : [Colors.white, const Color(0xFFEFF5F4)];
      foreground = colorScheme.onSurface;
      muted = colorScheme.onSurfaceVariant;
      statusIcon = Icons.flag_outlined;
      statusText = 'Mulai streak barumu hari ini';
    }

    final borderColor = todayPassed
        ? Colors.transparent
        : waitingCheckIn
        ? AppTheme.streakAmber.withValues(alpha: isDark ? 0.5 : 0.35)
        : colorScheme.outlineVariant.withValues(alpha: 0.6);

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: borderColor),
      ),
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(statusIcon, color: foreground, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  statusText,
                  style: TextStyle(
                    color: muted,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: Text(
                  '$currentStreak',
                  key: ValueKey<int>(currentStreak),
                  style: TextStyle(
                    color: foreground,
                    fontSize: 56,
                    fontWeight: FontWeight.w800,
                    height: 1,
                    letterSpacing: -1.5,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'hari berturut-turut',
                style: TextStyle(
                  color: muted,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: todayPassed
                ? OutlinedButton.icon(
                    onPressed: onToggleToday,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: BorderSide(
                        color: Colors.white.withValues(alpha: 0.55),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.undo_rounded, size: 18),
                    label: const Text(
                      'Batalkan Tanda Hari Ini',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  )
                : FilledButton.icon(
                    onPressed: onToggleToday,
                    style: FilledButton.styleFrom(
                      backgroundColor: waitingCheckIn
                          ? AppTheme.streakAmber
                          : colorScheme.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.check_rounded, size: 20),
                    label: const Text(
                      'Tandai Hari Ini Lolos',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _DayPill extends StatelessWidget {
  const _DayPill({
    required this.dayLabel,
    required this.dayNumber,
    required this.isPassed,
    required this.isToday,
  });

  final String dayLabel;
  final int dayNumber;
  final bool isPassed;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      children: [
        Text(
          dayLabel,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
            color: isToday ? colorScheme.primary : colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 6),
        AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: isPassed
                ? colorScheme.primary
                : colorScheme.surfaceContainerHighest.withValues(alpha: 0.65),
            shape: BoxShape.circle,
            border: isToday
                ? Border.all(
                    color: isPassed
                        ? colorScheme.primary
                        : colorScheme.primary.withValues(alpha: 0.9),
                    width: 2,
                  )
                : null,
          ),
          alignment: Alignment.center,
          child: isPassed
              ? const Icon(Icons.check_rounded, size: 18, color: Colors.white)
              : Text(
                  '$dayNumber',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
                    color: isToday
                        ? colorScheme.primary
                        : colorScheme.onSurfaceVariant,
                  ),
                ),
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.unit,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: iconColor, size: 20),
            const SizedBox(height: 10),
            Text(
              value,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                height: 1,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              unit,
              style: TextStyle(
                fontSize: 11,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
