import 'package:isar/isar.dart';

part 'important_date.g.dart';

/// A yearly date worth reaching out on, such as a birthday.
@embedded
class ImportantDate {
  static const birthday = 'Birthday';
  static const anniversary = 'Anniversary';

  /// [birthday], [anniversary] or the user's own wording.
  final String label;
  final int month;
  final int day;

  /// The year it first happened; null when unknown.
  final int? year;

  /// Adds a second reminder this many days early; 0 for the day itself only.
  final int remindDaysBefore;

  const ImportantDate({
    this.label = 'Birthday', // a literal: Isar's generated code can't see [birthday]
    this.month = 1,
    this.day = 1,
    this.year,
    this.remindDaysBefore = 0,
  });

  /// The next time this falls on or after the calendar day of [from].
  /// 29 February is kept on the 28th in years without one.
  DateTime nextOccurrence(DateTime from) {
    final today = DateTime(from.year, from.month, from.day);
    final thisYear = _inYear(from.year);
    return thisYear.isBefore(today) ? _inYear(from.year + 1) : thisYear;
  }

  DateTime _inYear(int y) {
    final lastDay = DateTime(y, month + 1, 0).day;
    return DateTime(y, month, day > lastDay ? lastDay : day);
  }

  /// Years completed on [occurrence], or null if the start year is unknown.
  int? yearsOn(DateTime occurrence) {
    final years = year == null ? 0 : occurrence.year - year!;
    return years > 0 ? years : null;
  }

  Map<String, dynamic> toJson() => {
        'label': label,
        'month': month,
        'day': day,
        'year': year,
        'remindDaysBefore': remindDaysBefore,
      };

  factory ImportantDate.fromJson(Map<String, dynamic> json) => ImportantDate(
        label: json['label'] as String,
        month: json['month'] as int,
        day: json['day'] as int,
        year: json['year'] as int?,
        remindDaysBefore: json['remindDaysBefore'] as int? ?? 0,
      );

  static List<ImportantDate>? listFromJson(Object? json) => (json as List?)
      ?.map((e) => ImportantDate.fromJson(Map<String, dynamic>.from(e as Map)))
      .toList();
}
