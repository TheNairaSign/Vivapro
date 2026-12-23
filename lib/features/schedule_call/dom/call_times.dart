import 'package:flutter/material.dart';

/// Whether [time] on [date] is no longer ahead of [now].
bool hasPassed(DateTime date, TimeOfDay time, DateTime now) =>
    !DateTime(date.year, date.month, date.day, time.hour, time.minute).isAfter(now);

/// The next full or half hour after [now]. Late in the evening that is
/// midnight, on the following day.
DateTime nextCallSlot(DateTime now) =>
    DateTime(now.year, now.month, now.day, now.hour, now.minute < 30 ? 30 : 60);
