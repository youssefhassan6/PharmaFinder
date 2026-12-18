import '../../domain/entities/opening_hours.dart';

/// Data transfer model for [OpeningPeriod].
final class OpeningPeriodModel {
  const OpeningPeriodModel({required this.opensAt, required this.closesAt});

  factory OpeningPeriodModel.fromJson(Map<String, Object?> json) {
    final opensAt = json['opensAt'] as String?;
    final closesAt = json['closesAt'] as String?;
    if (opensAt == null || closesAt == null) {
      throw const FormatException('OpeningPeriod requires opensAt and closesAt.');
    }
    return OpeningPeriodModel(opensAt: opensAt, closesAt: closesAt);
  }

  factory OpeningPeriodModel.fromEntity(OpeningPeriod entity) {
    return OpeningPeriodModel(
      opensAt: _formatTime(entity.opensAt),
      closesAt: _formatTime(entity.closesAt),
    );
  }

  final String opensAt;
  final String closesAt;

  OpeningPeriod toEntity() {
    return OpeningPeriod(
      opensAt: _parseTime(opensAt),
      closesAt: _parseTime(closesAt),
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'opensAt': opensAt,
    'closesAt': closesAt,
  };
}

/// Data transfer model for [SpecialDayOverride].
final class SpecialDayOverrideModel {
  const SpecialDayOverrideModel({
    required this.date,
    required this.periods,
    this.label,
  });

  factory SpecialDayOverrideModel.fromJson(Map<String, Object?> json) {
    final date = json['date'] as String?;
    final rawPeriods = json['periods'] as List<Object?>?;
    if (date == null || rawPeriods == null) {
      throw const FormatException('SpecialDayOverride requires date and periods.');
    }
    return SpecialDayOverrideModel(
      date: date,
      periods: rawPeriods
          .map(
            (item) => OpeningPeriodModel.fromJson(
              Map<String, Object?>.from(item! as Map),
            ),
          )
          .toList(),
      label: json['label'] as String?,
    );
  }

  factory SpecialDayOverrideModel.fromEntity(SpecialDayOverride entity) {
    return SpecialDayOverrideModel(
      date: _formatDate(entity.date),
      periods: entity.periods.map(OpeningPeriodModel.fromEntity).toList(),
      label: entity.label,
    );
  }

  final String date;
  final List<OpeningPeriodModel> periods;
  final String? label;

  SpecialDayOverride toEntity() {
    return SpecialDayOverride(
      date: _parseDate(date),
      periods: periods.map((period) => period.toEntity()),
      label: label,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'date': date,
    'periods': periods.map((period) => period.toJson()).toList(),
    if (label != null) 'label': label,
  };
}

/// Data transfer model for [OpeningHours].
final class OpeningHoursModel {
  const OpeningHoursModel({
    required this.timezone,
    required this.weeklyPeriods,
    this.specialDays = const <SpecialDayOverrideModel>[],
  });

  factory OpeningHoursModel.fromJson(Map<String, Object?> json) {
    final timezone = json['timezone'] as String?;
    final rawWeekly = json['weeklyPeriods'] as Map<Object?, Object?>?;
    if (timezone == null || rawWeekly == null) {
      throw const FormatException(
        'OpeningHours requires timezone and weeklyPeriods.',
      );
    }

    final weeklyPeriods = <String, List<OpeningPeriodModel>>{};
    for (final entry in rawWeekly.entries) {
      final key = entry.key as String;
      final value = entry.value as List<Object?>;
      weeklyPeriods[key] = value
          .map(
            (item) => OpeningPeriodModel.fromJson(
              Map<String, Object?>.from(item! as Map),
            ),
          )
          .toList();
    }

    final rawSpecialDays =
        (json['specialDays'] as List<Object?>?) ?? const <Object?>[];
    final specialDays = rawSpecialDays
        .map(
          (item) => SpecialDayOverrideModel.fromJson(
            Map<String, Object?>.from(item! as Map),
          ),
        )
        .toList();

    return OpeningHoursModel(
      timezone: timezone,
      weeklyPeriods: weeklyPeriods,
      specialDays: specialDays,
    );
  }

  factory OpeningHoursModel.fromEntity(OpeningHours entity) {
    return OpeningHoursModel(
      timezone: entity.timezone,
      weeklyPeriods: <String, List<OpeningPeriodModel>>{
        for (final entry in entity.weeklyPeriods.entries)
          entry.key.name:
              entry.value.map(OpeningPeriodModel.fromEntity).toList(),
      },
      specialDays:
          entity.specialDays.map(SpecialDayOverrideModel.fromEntity).toList(),
    );
  }

  final String timezone;
  final Map<String, List<OpeningPeriodModel>> weeklyPeriods;
  final List<SpecialDayOverrideModel> specialDays;

  OpeningHours toEntity() {
    final mappedWeekly = <Weekday, Iterable<OpeningPeriod>>{};
    for (final entry in weeklyPeriods.entries) {
      final weekday = Weekday.values.firstWhere(
        (day) => day.name == entry.key,
        orElse: () => throw FormatException('Unknown weekday: ${entry.key}'),
      );
      mappedWeekly[weekday] = entry.value.map((period) => period.toEntity());
    }

    return OpeningHours(
      timezone: timezone,
      weeklyPeriods: mappedWeekly,
      specialDays: specialDays.map((override) => override.toEntity()),
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'timezone': timezone,
    'weeklyPeriods': <String, Object?>{
      for (final entry in weeklyPeriods.entries)
        entry.key: entry.value.map((period) => period.toJson()).toList(),
    },
    'specialDays': specialDays.map((override) => override.toJson()).toList(),
  };
}

String _formatTime(LocalTime time) {
  final h = time.hour.toString().padLeft(2, '0');
  final m = time.minute.toString().padLeft(2, '0');
  return '$h:$m';
}

LocalTime _parseTime(String value) {
  final parts = value.split(':');
  if (parts.length != 2) {
    throw FormatException('Invalid HH:mm time: $value');
  }
  return LocalTime(
    hour: int.parse(parts[0]),
    minute: int.parse(parts[1]),
  );
}

String _formatDate(LocalDate date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

LocalDate _parseDate(String value) {
  final parts = value.split('-');
  if (parts.length != 3) {
    throw FormatException('Invalid YYYY-MM-DD date: $value');
  }
  return LocalDate(
    year: int.parse(parts[0]),
    month: int.parse(parts[1]),
    day: int.parse(parts[2]),
  );
}
