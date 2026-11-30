import 'package:flutter/foundation.dart';
import 'package:mdeps_flutter/gro/domain/gro_models.dart';

@immutable
class PublicHoliday {
  const PublicHoliday({
    required this.date,
    required this.localName,
    required this.name,
  });

  final DateTime date;
  final String localName;
  final String name;
}

abstract interface class PublicHolidayCatalog {
  Future<List<PublicHoliday>> getPublicHolidays({
    int year = 2026,
    String countryCode = 'PE',
  });
}

/// Governance rule: milestone dates are compared as local calendar dates,
/// deliberately ignoring time and timezone components.
abstract final class MilestoneHolidayPolicy {
  static PublicHoliday? holidayOnDate(
    DateTime targetDate,
    Iterable<PublicHoliday> holidays,
  ) {
    for (final holiday in holidays) {
      if (_sameDate(targetDate, holiday.date)) return holiday;
    }
    return null;
  }

  static PublicHoliday? holidayFor(
    Milestone milestone,
    Iterable<PublicHoliday> holidays,
  ) => holidayOnDate(milestone.targetDate, holidays);

  static bool fallsOnPublicHoliday(
    Milestone milestone,
    Iterable<PublicHoliday> holidays,
  ) => holidayFor(milestone, holidays) != null;

  static bool _sameDate(DateTime left, DateTime right) =>
      left.year == right.year &&
      left.month == right.month &&
      left.day == right.day;
}
