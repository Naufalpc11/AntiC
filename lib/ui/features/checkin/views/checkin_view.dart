import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/utils/date_key.dart';
import '../../../core/widgets/app_toast.dart';
import '../view_models/checkin_view_model.dart';

class CheckinView extends StatelessWidget {
  const CheckinView({super.key, required this.viewModel});

  final CheckinViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final cs = Theme.of(context).colorScheme;
        final leading = viewModel.leadingEmptyCells;
        final daysCount = viewModel.daysInFocusedMonth;
        final totalCells = leading + daysCount;
        final elapsed = viewModel.elapsedDaysInFocusedMonth;
        final passed = viewModel.passedCountInFocusedMonth;
        final ratio = elapsed > 0 ? (passed / elapsed).clamp(0.0, 1.0) : 0.0;

        return SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                children: [
                  Row(
                    children: [
                      Text(
                        'Catat',
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.4,
                            ),
                      ),
                      const Spacer(),
                      if (!viewModel.isCurrentMonth)
                        TextButton(
                          onPressed: viewModel.jumpToCurrentMonth,
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                          ),
                          child: const Text('Hari ini'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Google Calendar–style clean calendar card
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 16),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              IconButton(
                                onPressed: viewModel.previousMonth,
                                tooltip: 'Bulan sebelumnya',
                                icon: const Icon(Icons.chevron_left_rounded),
                              ),
                              Expanded(
                                child: Text(
                                  viewModel.focusedMonthLabel,
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w600),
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
                          const SizedBox(height: 8),

                          // Weekday header
                          Row(
                            children: DateKey.weekdaysShort
                                .map(
                                  (label) => Expanded(
                                    child: Center(
                                      child: Text(
                                        label,
                                        maxLines: 1,
                                        softWrap: false,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: cs.onSurfaceVariant,
                                        ),
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                          const SizedBox(height: 8),

                          // Day grid
                          GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: totalCells,
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 7,
                                  mainAxisSpacing: 6,
                                  crossAxisSpacing: 2,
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
                                    : () => _onTapDay(context, date),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Compact month progress bar
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Text(
                                'Progres bulan ini',
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(fontWeight: FontWeight.w600),
                              ),
                              const Spacer(),
                              Text(
                                '$passed / $elapsed hari',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: cs.primary,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              value: ratio,
                              minHeight: 7,
                              backgroundColor: cs.primaryContainer,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _LegendDot(
                                color: cs.primary,
                                label: 'Ditandai',
                                outlined: false,
                              ),
                              const SizedBox(width: 20),
                              _LegendDot(
                                color: cs.primary,
                                label: 'Hari ini',
                                outlined: true,
                              ),
                            ],
                          ),
                        ],
                      ),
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

  Future<void> _onTapDay(BuildContext context, DateTime date) async {
    HapticFeedback.selectionClick();
    final result = await viewModel.toggleDate(date);
    if (!context.mounted || result == null) return;
    final label = DateKey.formatShortDate(date);
    AppToast.show(
      context,
      result ? '$label ditandai' : '$label dibatalkan',
      actionLabel: result ? null : 'Urungkan',
      onAction: result ? null : () => viewModel.setPassed(date, true),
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
    final cs = Theme.of(context).colorScheme;

    return Semantics(
      button: !isFuture,
      selected: isPassed,
      label: 'Tanggal $day${isPassed ? ", ditandai" : ""}',
      child: Center(
        child: AspectRatio(
          aspectRatio: 1,
          child: Padding(
            padding: const EdgeInsets.all(2),
            child: InkWell(
              onTap: onTap,
              customBorder: const CircleBorder(),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isPassed ? cs.primary : Colors.transparent,
                  border: isToday && !isPassed
                      ? Border.all(color: cs.primary, width: 1.8)
                      : null,
                ),
                alignment: Alignment.center,
                child: Text(
                  '$day',
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: isPassed || isToday
                        ? FontWeight.w700
                        : FontWeight.w500,
                    color: isFuture
                        ? cs.onSurface.withValues(alpha: 0.28)
                        : isPassed
                        ? cs.onPrimary
                        : isToday
                        ? cs.primary
                        : cs.onSurface,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({
    required this.color,
    required this.label,
    required this.outlined,
  });

  final Color color;
  final String label;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: outlined ? Colors.transparent : color,
            shape: BoxShape.circle,
            border: outlined ? Border.all(color: color, width: 1.8) : null,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
