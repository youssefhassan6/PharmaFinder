import 'package:flutter/material.dart';

import '../../domain/entities/opening_hours.dart';

/// Displays branch [OpeningHours] schedule data without inventing unagreed
/// overnight or holiday open-now rules.
class OpeningHoursCard extends StatelessWidget {
  const OpeningHoursCard({required this.openingHours, super.key});

  final OpeningHours? openingHours;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final schedule = openingHours;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(
                  Icons.schedule_outlined,
                  size: 20,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text('Opening Hours', style: theme.textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 12),
            if (schedule == null)
              Text(
                'Opening hours have not been provided for this branch.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              )
            else ...<Widget>[
              Text(
                'Schedule timezone: ${schedule.timezone}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              if (schedule.weeklyPeriods.isEmpty)
                Text(
                  'No weekly periods listed.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                )
              else
                ...Weekday.values.map((day) {
                  final periods = schedule.weeklyPeriods[day];
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        SizedBox(
                          width: 110,
                          child: Text(
                            _weekdayLabel(day),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            _formatPeriods(periods),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: (periods == null || periods.isEmpty)
                                  ? theme.colorScheme.onSurfaceVariant
                                  : theme.colorScheme.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              if (schedule.specialDays.isNotEmpty) ...<Widget>[
                const Divider(height: 24),
                Text('Special Day Overrides', style: theme.textTheme.titleSmall),
                const SizedBox(height: 8),
                ...schedule.specialDays.map(
                  (override) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        SizedBox(
                          width: 110,
                          child: Text(
                            _formatLocalDate(override.date),
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            _formatSpecialDay(override),
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

String _weekdayLabel(Weekday day) {
  return switch (day) {
    Weekday.monday => 'Monday',
    Weekday.tuesday => 'Tuesday',
    Weekday.wednesday => 'Wednesday',
    Weekday.thursday => 'Thursday',
    Weekday.friday => 'Friday',
    Weekday.saturday => 'Saturday',
    Weekday.sunday => 'Sunday',
  };
}

String _formatPeriods(List<OpeningPeriod>? periods) {
  if (periods == null || periods.isEmpty) {
    return 'No scheduled hours';
  }
  return periods
      .map(
        (period) =>
            '${_formatLocalTime(period.opensAt)} – ${_formatLocalTime(period.closesAt)}',
      )
      .join(', ');
}

String _formatSpecialDay(SpecialDayOverride override) {
  final scheduleText = override.periods.isEmpty
      ? 'Closed'
      : _formatPeriods(override.periods);
  if (override.label == null) {
    return scheduleText;
  }
  return '${override.label}: $scheduleText';
}

String _formatLocalTime(LocalTime time) {
  final h = time.hour.toString().padLeft(2, '0');
  final m = time.minute.toString().padLeft(2, '0');
  return '$h:$m';
}

String _formatLocalDate(LocalDate date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}
