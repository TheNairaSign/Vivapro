import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vivapro/features/schedule_call/dom/call_times.dart';
import 'package:vivapro/pages/navigation/widgets/schedule_call/time_selection_card.dart';

void main() {
  test('hasPassed compares the full date and time', () {
    final now = DateTime(2026, 12, 23, 16, 10);
    expect(hasPassed(now, const TimeOfDay(hour: 16, minute: 0), now), isTrue);
    expect(hasPassed(now, const TimeOfDay(hour: 16, minute: 10), now), isTrue);
    expect(hasPassed(now, const TimeOfDay(hour: 16, minute: 30), now), isFalse);
    expect(hasPassed(DateTime(2026, 12, 24), const TimeOfDay(hour: 0, minute: 0), now), isFalse);
  });

  test('nextCallSlot rounds up to the next half hour, into tomorrow if needed', () {
    expect(nextCallSlot(DateTime(2026, 12, 31, 16, 10)), DateTime(2026, 12, 31, 16, 30));
    expect(nextCallSlot(DateTime(2026, 12, 31, 16, 30)), DateTime(2026, 12, 31, 17));
    expect(nextCallSlot(DateTime(2026, 12, 31, 23, 45)), DateTime(2027));
  });

  testWidgets('only times still ahead can be tapped', (tester) async {
    final picked = <TimeOfDay>[];
    Future<void> tapMidnight(DateTime? date) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: TimeSelectionCard(
            key: UniqueKey(),
            date: date,
            selectedTime: const TimeOfDay(hour: 0, minute: 30),
            onTimeSelected: picked.add,
          ),
        ),
      ));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('12:00 AM'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('12:00 AM'));
    }

    final today = DateTime.now();
    await tapMidnight(today);
    expect(picked, isEmpty);
    await tapMidnight(DateTime(today.year, today.month, today.day + 1));
    await tapMidnight(null);
    expect(picked, hasLength(2));
  });
}
