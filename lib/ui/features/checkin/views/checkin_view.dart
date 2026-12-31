import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/utils/date_key.dart';
import '../view_models/checkin_view_model.dart';

class CheckinView extends StatelessWidget {
  const CheckinView({super.key, required this.viewModel});

  final CheckinViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final colorScheme = Theme.of(context).colorScheme;
        final leading = viewModel.leadingEmptyCells;
        final daysCount = viewModel.daysInFocusedMonth;
        final totalCells = leading + daysCount;
        final elapsed = viewModel.elapsedDaysInFocusedMonth;
        final passed = viewModel.passedCountInFocusedMonth;

        return SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Catat',
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.5,
                              ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Ketuk tanggal untuk menandai atau membatalkan.',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: colorScheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  if (!viewModel.isCurrentMonth)
                    TextButton(
                      onPressed: viewModel.jumpToCurrentMonth,
                      child: const Text('Hari Ini'),
                    ),
                ],
              ),
              const SizedBox(height: 18),

              // Calendar card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      // Month header
                      Row(
                        children: [
                          IconButton(
                            onPressed: viewModel.previousMonth,
                            tooltip: 'Bulan sebelumnya',
                            icon: const Icon(Icons.chevron_left_rounded),
                          ),
                          Expanded(
                            child: Column(
                              children: [
                                Text(
                                  viewModel.focusedMonthLabel,
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '$passed dari $elapsed hari lolos',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: viewModel.canGoNextMonth
                                ? viewModel.nextMonth
                                : null,
                            tooltip: 'Bulan berikutnya',
                            icon: const Icon(Icons.chevron_right_rounded),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Weekday header
                      Row(
                        children: DateKey.weekdaysShort
                            .map(
                              (label) => Expanded(
                                child: Center(
                                  child: Text(
                                    label,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                      const SizedBox(height: 10),

                      // Calendar day grid
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: totalCells,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 7,
                              mainAxisSpacing: 8,
                              crossAxisSpacing: 6,
                              childAspectRatio: 1,
                            ),
                        itemBuilder: (context, index) {
                          if (index < leading) {
                            return const SizedBox.shrink();
                          }

                          final day = index - leading + 1;
                          final date = viewModel.dateForDay(day);
                          final isPassed = viewModel.isPassed(date);
                          final isToday = viewModel.isToday(date);
                          final isFuture = viewModel.isFuture(date);

                          return _CalendarDayCell(
                            day: day,
                            isPassed: isPassed,
                            isToday: isToday,
                            isFuture: isFuture,
                            onTap: isFuture
                                ? null
                                : () async {
                                    HapticFeedback.lightImpact();
                                    final result = await viewModel.toggleDate(
                                      date,
                                    );
                                    if (!context.mounted || result == null) {
                                      return;
                                    }
                                    final label = DateKey.formatShortDate(date);
                                    ScaffoldMessenger.of(context)
                                      ..hideCurrentSnackBar()
                                      ..showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            result
                                                ? '$label ditandai lolos.'
                                                : 'Tanda $label dibatalkan.',
                                          ),
                                          action: result
                                              ? null
                                              : SnackBarAction(
                                                  label: 'Urungkan',
                                                  onPressed: () {
                                                    viewModel.setPassed(
                                                      date,
                                                      true,
                                                    );
                                                  },
                                                ),
                                        ),
                                      );
                                  },
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Legend
              Wrap(
                spacing: 16,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  _LegendItem(
                    color: colorScheme.primary,
                    label: 'Lolos',
                    outlined: false,
                  ),
                  _LegendItem(
                    color: colorScheme.primary,
                    label: 'Hari ini',
                    outlined: true,
                  ),
                  _LegendItem(
                    color: colorScheme.surfaceContainerHighest,
                    label: 'Belum ditandai',
                    outlined: false,
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Subtle helper card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: 20,
                        color: colorScheme.primary,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Tanggal hari ini maupun hari-hari sebelumnya bisa diklik untuk menandai atau membatalkan. Tanggal mendatang dikunci otomatis.',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                                height: 1.4,
                              ),
                        ),
                      ),
                    ],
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

class _CalendarDayCell extends StatelessWidget {
  const _CalendarDayCell({
    required this.day,
    required this.isPassed,
    required this.isToday,
    required this.isFuture,
    required this.onTap,
  });

  final int day;
  final bool isPassed;
  final bool isToday;
  final bool isFuture;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    final Color bgColor;
    final Color textColor;
    if (isFuture) {
      bgColor = Colors.transparent;
      textColor = colorScheme.onSurface.withValues(alpha: 0.28);
    } else if (isPassed) {
      bgColor = colorScheme.primary;
      textColor = Colors.white;
    } else {
      bgColor = colorScheme.surfaceContainerHighest.withValues(alpha: 0.45);
      textColor = isToday ? colorScheme.primary : colorScheme.onSurface;
    }

    return Semantics(
      button: !isFuture,
      selected: isPassed,
      label: 'Tanggal $day${isPassed ? ", sudah lolos" : ", belum ditandai"}',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(14),
            border: isToday
                ? Border.all(color: colorScheme.primary, width: 2)
                : null,
          ),
          alignment: Alignment.center,
          child: isPassed
              ? Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '$day',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: textColor,
                        height: 1.05,
                      ),
                    ),
                    const Icon(
                      Icons.check_rounded,
                      size: 13,
                      color: Colors.white,
                    ),
                  ],
                )
              : Text(
                  '$day',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: isToday ? FontWeight.w800 : FontWeight.w500,
                    color: textColor,
                  ),
                ),
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.color,
    required this.label,
    required this.outlined,
  });

  final Color color;
  final String label;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: outlined ? Colors.transparent : color,
            borderRadius: BorderRadius.circular(4),
            border: outlined ? Border.all(color: color, width: 2) : null,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(fontSize: 12, color: colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}
