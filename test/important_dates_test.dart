import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vivapro/core/enums/call_frequency.dart';
import 'package:vivapro/core/enums/priority.dart';
import 'package:vivapro/core/services/important_dates_service.dart';
import 'package:vivapro/core/services/notification_service.dart';
import 'package:vivapro/features/contacts/data/favorite_contact.dart';
import 'package:vivapro/features/contacts/data/important_date.dart';
import 'package:vivapro/features/contacts/presentation/widgets/favorites/important_date_sheet.dart';

FavoriteContact favorite(String id, List<ImportantDate>? dates) => FavoriteContact(
      id: id,
      priority: CallPriority.medium,
      callFrequency: CallFrequency.weekly,
      contactDetailsJson: jsonEncode(Contact(id: id, displayName: id).toJson()),
      importantDates: dates,
    );

void main() {
  group('nextOccurrence', () {
    const march4 = ImportantDate(month: 3, day: 4, year: 1996);

    test('is today on the day itself, whatever the time', () {
      expect(march4.nextOccurrence(DateTime(2026, 3, 4, 23, 59)), DateTime(2026, 3, 4));
    });

    test('rolls over to next year once passed', () {
      expect(march4.nextOccurrence(DateTime(2026, 3, 5)), DateTime(2027, 3, 4));
    });

    test('keeps 29 February on the 28th in ordinary years', () {
      const leap = ImportantDate(month: 2, day: 29);
      expect(leap.nextOccurrence(DateTime(2026, 1, 1)), DateTime(2026, 2, 28));
      expect(leap.nextOccurrence(DateTime(2028, 1, 1)), DateTime(2028, 2, 29));
    });
  });

  test('upcomingDates sorts by date, across new year, within the window', () {
    final now = DateTime(2026, 12, 23, 10);
    final result = upcomingDates([
      favorite('Late', const [ImportantDate(month: 2, day: 1)]),
      favorite('Ada', const [ImportantDate(month: 1, day: 5, year: 1997)]),
      favorite('Ben', const [ImportantDate(label: ImportantDate.anniversary, month: 12, day: 24)]),
      favorite('None', null),
    ], now);

    expect(
      result.map((d) => [d.title, d.when(now), d.milestone]),
      [
        ["Ben's anniversary", 'Tomorrow', null],
        ["Ada's birthday", 'Tue, Jan 5', 'turns 30'],
      ],
    );
  });

  test('datesOn shows a date every year from when it first happened', () {
    final favorites = [
      favorite('Ada', const [ImportantDate(month: 3, day: 4, year: 2026)]),
      favorite('Leap', const [ImportantDate(month: 2, day: 29)]),
    ];
    // The calendar passes UTC days.
    expect(datesOn(favorites, DateTime.utc(2027, 3, 4)).single.milestone, 'turns 1');
    expect(datesOn(favorites, DateTime.utc(2026, 3, 4)), hasLength(1));
    expect(datesOn(favorites, DateTime.utc(2025, 3, 4)), isEmpty);
    expect(datesOn(favorites, DateTime.utc(2027, 3, 5)), isEmpty);
    expect(datesOn(favorites, DateTime.utc(2027, 2, 28)).single.contact.id, 'Leap');
  });

  group('planDateReminders', () {
    const date = ImportantDate(month: 3, day: 4, year: 1996, remindDaysBefore: 3);

    test('books the early reminder and the day itself', () {
      final plan = planDateReminders([favorite('Ada', const [date])], DateTime(2026, 2, 1));
      expect(plan.map((r) => r.fireAt), [DateTime(2026, 3, 1, 9), DateTime(2026, 3, 4, 9)]);
      expect(plan.map(NotificationService.dateReminderText), [
        ("Ada's birthday is in 3 days", 'Wednesday, March 4 · turns 30'),
        ("Ada's birthday is today", 'Turns 30. A good day to call.'),
      ]);
    });

    test('moves reminders whose time has passed to next year', () {
      final plan = planDateReminders([favorite('Ada', const [date])], DateTime(2026, 3, 4, 9, 30));
      expect(plan.map((r) => r.fireAt), [DateTime(2027, 3, 1, 9), DateTime(2027, 3, 4, 9)]);
    });

    test('keeps only the nearest ones', () {
      final many = [
        for (var d = 28; d >= 1; d--) favorite('c$d', [ImportantDate(month: 5, day: d)]),
      ];
      final plan = planDateReminders(many, DateTime(2026, 4, 1));
      expect(plan.map((r) => r.upcoming.contact.id), [for (var d = 1; d <= 10; d++) 'c$d']);
    });
  });

  test('reads dates from a phone contact, ignoring placeholder years', () {
    final dates = importantDatesFrom(const Contact(id: '1', events: [
      Event(month: 3, day: 4, year: 1604, label: Label(EventLabel.birthday)),
      Event(month: 6, day: 1, year: 2015, label: Label(EventLabel.custom, 'Graduation')),
    ]));
    expect(dates.map((d) => (d.label, d.month, d.day, d.year)), [
      ('Birthday', 3, 4, null),
      ('Graduation', 6, 1, 2015),
    ]);
  });

  test('dates survive the backup format and copyWith; null stays null', () {
    final original = favorite('Ada', const [ImportantDate(month: 3, day: 4, year: 1996, remindDaysBefore: 7)]);
    final restored = FavoriteContact.fromJson(jsonDecode(jsonEncode(original.copyWith().toJson())));
    expect(restored.importantDates!.single.toJson(), original.importantDates!.single.toJson());
    expect(FavoriteContact.fromJson(jsonDecode(jsonEncode(favorite('B', null).toJson()))).importantDates, isNull);
    expect(FavoriteContact.fromJson(jsonDecode(jsonEncode(favorite('B', const []).toJson()))).importantDates, isEmpty);
  });

  testWidgets('sheet requires a name for other dates and a sensible year', (tester) async {
    ImportantDate? saved;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async => saved = await showModalBottomSheet<ImportantDate>(
              context: context,
              isScrollControlled: true,
              builder: (_) => const ImportantDateSheet(initial: ImportantDate(month: 2, day: 29)),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Other'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Optional'), '2015');
    await tester.tap(find.text('Save date'));
    await tester.pumpAndSettle();
    expect(find.text('Give the date a name'), findsOneWidget);
    expect(find.text('No Feb 29 that year'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextFormField, 'e.g. Graduation'), 'Graduation');
    await tester.enterText(find.widgetWithText(TextFormField, 'Optional'), '2016');
    await tester.tap(find.text('Save date'));
    await tester.pumpAndSettle();
    expect((saved?.label, saved?.month, saved?.day, saved?.year), ('Graduation', 2, 29, 2016));
  });
}
