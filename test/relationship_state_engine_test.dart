import 'dart:convert';

import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vivapro/core/enums/call_frequency.dart';
import 'package:vivapro/core/enums/priority.dart';
import 'package:vivapro/core/services/relationship_state_engine.dart';
import 'package:vivapro/features/contacts/data/favorite_contact.dart';

FavoriteContact contact({
  required CallFrequency frequency,
  DateTime? lastInteractionAt,
  DateTime? createdAt,
  List<int>? weekdays,
  List<int>? monthDays,
  CallPriority priority = CallPriority.high,
}) {
  return FavoriteContact(
    id: 'c1',
    priority: priority,
    callFrequency: frequency,
    lastInteractionAt: lastInteractionAt,
    createdAt: createdAt,
    contactDetailsJson: jsonEncode(Contact(id: 'c1', displayName: 'Ada').toJson()),
    checkupWeekdays: weekdays,
    checkupMonthDays: monthDays,
  );
}

void main() {
  // Wednesday 16 December 2026, 10:00.
  final now = DateTime(2026, 12, 16, 10);

  setUp(() => RelationshipStateEngine.clock = () => now);
  tearDown(() => RelationshipStateEngine.clock = DateTime.now);

  RelationshipState stateOf(FavoriteContact c) => RelationshipStateEngine.calculateState(c);

  test('never contacted', () {
    expect(stateOf(contact(frequency: CallFrequency.weekly)), RelationshipState.neverContacted);
  });

  group('rolling window (daily / yearly)', () {
    test('daily: called today is on track, two days ago is overdue', () {
      expect(stateOf(contact(frequency: CallFrequency.daily, lastInteractionAt: now)), RelationshipState.onTrack);
      expect(
        stateOf(contact(frequency: CallFrequency.daily, lastInteractionAt: now.subtract(const Duration(days: 2)))),
        RelationshipState.overdue,
      );
    });

    test('yearly: 80% of the year is approaching, 100% is overdue', () {
      FavoriteContact daysAgo(int d) =>
          contact(frequency: CallFrequency.yearly, lastInteractionAt: now.subtract(Duration(days: d)));
      expect(stateOf(daysAgo(100)), RelationshipState.onTrack);
      expect(stateOf(daysAgo(300)), RelationshipState.approachingOverdue);
      expect(stateOf(daysAgo(365)), RelationshipState.overdue);
    });
  });

  group('weekly (calendar-anchored)', () {
    test('checkup day is today and not called yet: overdue', () {
      final c = contact(
        frequency: CallFrequency.weekly,
        weekdays: [DateTime.wednesday],
        lastInteractionAt: DateTime(2026, 12, 14), // Monday
      );
      expect(stateOf(c), RelationshipState.overdue);
    });

    test('called on the checkup day: on track until the next one', () {
      final c = contact(
        frequency: CallFrequency.weekly,
        weekdays: [DateTime.wednesday],
        lastInteractionAt: DateTime(2026, 12, 16, 9),
      );
      expect(stateOf(c), RelationshipState.onTrack);
      expect(RelationshipStateEngine.getNextCallDate(c), DateTime(2026, 12, 23));
    });

    test('missed checkup stays overdue within the 2-day grace window', () {
      final c = contact(
        frequency: CallFrequency.weekly,
        weekdays: [DateTime.monday], // missed 14 Dec, 2 days ago
        lastInteractionAt: DateTime(2026, 12, 1),
      );
      expect(stateOf(c), RelationshipState.overdue);
    });

    test('missed checkup rolls over after the grace window', () {
      final c = contact(
        frequency: CallFrequency.weekly,
        weekdays: [DateTime.sunday], // missed 13 Dec, 3 days ago; next is 20 Dec
        lastInteractionAt: DateTime(2026, 12, 1),
      );
      expect(stateOf(c), RelationshipState.onTrack);
    });

    test('next checkup tomorrow: approaching overdue', () {
      final c = contact(
        frequency: CallFrequency.weekly,
        weekdays: [DateTime.thursday],
        lastInteractionAt: DateTime(2026, 12, 11), // called on last Thursday
      );
      expect(stateOf(c), RelationshipState.approachingOverdue);
      expect(RelationshipStateEngine.getDaysUntilOverdue(c), 1);
    });

    test('no saved weekday falls back to the weekday the contact was created', () {
      final c = contact(
        frequency: CallFrequency.weekly,
        createdAt: DateTime(2026, 11, 4), // a Wednesday
        lastInteractionAt: DateTime(2026, 12, 14),
      );
      expect(RelationshipStateEngine.effectiveWeekdays(c), [DateTime.wednesday]);
      expect(stateOf(c), RelationshipState.overdue);
    });
  });

  group('monthly (calendar-anchored)', () {
    test('missed within the 5-day grace window: overdue', () {
      final c = contact(
        frequency: CallFrequency.monthly,
        monthDays: [12], // 4 days ago
        lastInteractionAt: DateTime(2026, 11, 20),
      );
      expect(stateOf(c), RelationshipState.overdue);
    });

    test('missed beyond the grace window: rolls over to next month', () {
      final c = contact(
        frequency: CallFrequency.monthly,
        monthDays: [10], // 6 days ago
        lastInteractionAt: DateTime(2026, 11, 20),
      );
      expect(stateOf(c), RelationshipState.onTrack);
      expect(RelationshipStateEngine.getNextCallDate(c), DateTime(2027, 1, 10));
    });

    test('day 31 is clamped to the last day of a shorter month', () {
      RelationshipStateEngine.clock = () => DateTime(2026, 11, 30, 10);
      final c = contact(
        frequency: CallFrequency.monthly,
        monthDays: [31],
        lastInteractionAt: DateTime(2026, 11, 1),
      );
      expect(stateOf(c), RelationshipState.overdue);
      expect(RelationshipStateEngine.getNextCallDate(c), DateTime(2026, 11, 30));
    });
  });

  group('custom', () {
    test('uses whichever weekday or month day was most recently due', () {
      final c = contact(
        frequency: CallFrequency.custom,
        weekdays: [DateTime.friday], // last due 11 Dec
        monthDays: [15], // last due yesterday
        lastInteractionAt: DateTime(2026, 12, 12), // after Friday, before the 15th
      );
      expect(stateOf(c), RelationshipState.overdue);
    });

    test('nothing configured falls back to the creation weekday', () {
      final c = contact(
        frequency: CallFrequency.custom,
        createdAt: DateTime(2026, 11, 4), // a Wednesday
        lastInteractionAt: DateTime(2026, 12, 16, 9),
      );
      expect(stateOf(c), RelationshipState.onTrack);
      expect(RelationshipStateEngine.getNextCallDate(c), DateTime(2026, 12, 23));
    });
  });

  test('daylight saving change does not shift the checkup date', () {
    // In zones where clocks go forward on Sun 29 Mar 2026 (e.g. Europe/London),
    // subtracting 48h from midnight on Tue 31 Mar lands on Sat 28 Mar 23:00.
    // Run with TZ=Europe/London to exercise this; elsewhere it passes trivially.
    RelationshipStateEngine.clock = () => DateTime(2026, 3, 31, 10);
    final c = contact(
      frequency: CallFrequency.weekly,
      weekdays: [DateTime.sunday],
      lastInteractionAt: DateTime(2026, 3, 28, 23, 30), // Saturday night: before the checkup
    );
    expect(stateOf(c), RelationshipState.overdue);
  });

  test('sortByCallPriority puts overdue before never-contacted before on-track', () {
    final overdue = contact(frequency: CallFrequency.daily, lastInteractionAt: now.subtract(const Duration(days: 3)));
    final never = contact(frequency: CallFrequency.daily);
    final onTrack = contact(frequency: CallFrequency.daily, lastInteractionAt: now);
    expect(RelationshipStateEngine.sortByCallPriority([onTrack, never, overdue]), [overdue, never, onTrack]);
  });

  test('user priority breaks ties within a state but never outranks urgency', () {
    FavoriteContact daily(CallPriority p, int daysAgo) => contact(
          frequency: CallFrequency.daily,
          lastInteractionAt: now.subtract(Duration(days: daysAgo)),
          priority: p,
        );
    final lowLongOverdue = daily(CallPriority.low, 9);
    final highOverdue = daily(CallPriority.high, 2);
    final highOnTrack = daily(CallPriority.high, 0);
    expect(
      RelationshipStateEngine.sortByCallPriority([highOnTrack, lowLongOverdue, highOverdue]),
      [highOverdue, lowLongOverdue, highOnTrack],
    );
  });
}
