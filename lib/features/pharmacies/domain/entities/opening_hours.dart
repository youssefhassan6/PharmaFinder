enum Weekday { monday, tuesday, wednesday, thursday, friday, saturday, sunday }

final class LocalTime {
  LocalTime({required this.hour, required this.minute}) {
    if (hour < 0 || hour > 23) {
      throw ArgumentError.value(hour, 'hour', 'Must be between 0 and 23.');
    }
    if (minute < 0 || minute > 59) {
      throw ArgumentError.value(minute, 'minute', 'Must be between 0 and 59.');
    }
  }

  final int hour;
  final int minute;
}

final class LocalDate {
  LocalDate({required this.year, required this.month, required this.day}) {
    final normalized = DateTime.utc(year, month, day);
    if (normalized.year != year ||
        normalized.month != month ||
        normalized.day != day) {
      throw ArgumentError('Invalid local calendar date.');
    }
  }

  final int year;
  final int month;
  final int day;
}

final class OpeningPeriod {
  const OpeningPeriod({required this.opensAt, required this.closesAt});

  final LocalTime opensAt;
  final LocalTime closesAt;
}

final class SpecialDayOverride {
  SpecialDayOverride({
    required this.date,
    required Iterable<OpeningPeriod> periods,
    this.label,
  }) : periods = List<OpeningPeriod>.unmodifiable(periods) {
    if (label != null && label!.trim().isEmpty) {
      throw ArgumentError.value(label, 'label', 'Must not be blank.');
    }
  }

  final LocalDate date;
  final List<OpeningPeriod> periods;
  final String? label;
}

final class OpeningHours {
  OpeningHours({
    required this.timezone,
    required Map<Weekday, Iterable<OpeningPeriod>> weeklyPeriods,
    Iterable<SpecialDayOverride> specialDays = const <SpecialDayOverride>[],
  }) : weeklyPeriods = Map<Weekday, List<OpeningPeriod>>.unmodifiable(
         weeklyPeriods.map(
           (day, periods) =>
               MapEntry(day, List<OpeningPeriod>.unmodifiable(periods)),
         ),
       ),
       specialDays = List<SpecialDayOverride>.unmodifiable(specialDays) {
    if (timezone.trim().isEmpty) {
      throw ArgumentError.value(
        timezone,
        'timezone',
        'Must be an IANA timezone ID.',
      );
    }
  }

  final String timezone;
  final Map<Weekday, List<OpeningPeriod>> weeklyPeriods;
  final List<SpecialDayOverride> specialDays;
}
