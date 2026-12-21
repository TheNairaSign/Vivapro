import 'dart:convert';

import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vivapro/core/enums/call_frequency.dart';
import 'package:vivapro/core/enums/priority.dart';
import 'package:vivapro/core/services/checkup_reminder_service.dart';
import 'package:vivapro/features/contacts/data/favorite_contact.dart';

FavoriteContact contact(String id, CallFrequency frequency, {List<int>? weekdays, List<int>? monthDays}) {
  return FavoriteContact(
    id: id,
    priority: CallPriority.values.first,
    callFrequency: frequency,
    createdAt: DateTime(2026, 11, 4), // a Wednesday, the 4th
    contactDetailsJson: jsonEncode(Contact(id: id, displayName: id).toJson()),
    checkupWeekdays: weekdays,
    checkupMonthDays: monthDays,
  );
}

void main() {
  test('groups contacts by check-up day and skips rolling-window frequencies', () {
    final slots = buildCheckupSlots([
      contact('ada', CallFrequency.weekly, weekdays: [DateTime.monday, DateTime.thursday]),
      contact('ben', CallFrequency.weekly, weekdays: [DateTime.monday]),
      contact('cy', CallFrequency.monthly, monthDays: [15]),
      contact('dee', CallFrequency.custom, weekdays: [DateTime.monday], monthDays: [1]),
      contact('eve', CallFrequency.daily),
      contact('fay', CallFrequency.yearly),
    ]);

    String describe(CheckupSlot s) =>
        '${s.weekday != null ? 'w${s.weekday}' : 'm${s.monthDay}'}:${s.contacts.map((c) => c.id).join(',')}';

    expect(slots.map(describe), ['w1:ada,ben,dee', 'w4:ada', 'm1:dee', 'm15:cy']);
    expect(slots.map((s) => s.notificationId).toSet().length, slots.length);
  });

  test('contacts with no saved days fall back to the creation date', () {
    final slots = buildCheckupSlots([
      contact('ada', CallFrequency.weekly),
      contact('ben', CallFrequency.monthly),
    ]);
    expect(slots.map((s) => (s.weekday, s.monthDay)), [(DateTime.wednesday, null), (null, 4)]);
  });
}
