import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:vivapro/core/services/notification_service.dart';
import 'package:vivapro/features/contacts/data/favorite_cache_service.dart';
import 'package:vivapro/features/contacts/data/favorite_contact.dart';
import 'package:vivapro/features/contacts/data/important_date.dart';

/// One coming occurrence of a favorite's [ImportantDate].
@immutable
class UpcomingDate {
  final FavoriteContact contact;
  final ImportantDate date;
  final DateTime occurrence;

  const UpcomingDate(this.contact, this.date, this.occurrence);

  /// "Ada's birthday", or "Ada: Graduation" for the user's own wording.
  String get title {
    final name = contact.contactDetails.displayName ?? 'A friend';
    return switch (date.label) {
      ImportantDate.birthday || ImportantDate.anniversary => "$name's ${date.label.toLowerCase()}",
      _ => '$name: ${date.label}',
    };
  }

  /// "turns 30" or "5 years"; null when the year is unknown.
  String? get milestone {
    final years = date.yearsOn(occurrence);
    if (years == null) return null;
    if (date.label == ImportantDate.birthday) return 'turns $years';
    return years == 1 ? '1 year' : '$years years';
  }

  /// "Today", "Tomorrow" or "Thu, Mar 4", seen from [now].
  String when(DateTime now) {
    // Counted in UTC, where every day has 24 hours.
    final days = DateTime.utc(occurrence.year, occurrence.month, occurrence.day)
        .difference(DateTime.utc(now.year, now.month, now.day))
        .inDays;
    return switch (days) {
      0 => 'Today',
      1 => 'Tomorrow',
      _ => DateFormat('EEE, MMM d').format(occurrence),
    };
  }
}

/// A notification to book for [upcoming], on the day or [daysBefore] it.
@immutable
class DateReminder {
  final UpcomingDate upcoming;
  final int daysBefore;
  final DateTime fireAt;

  const DateReminder(this.upcoming, this.daysBefore, this.fireAt);
}

/// Every favorite's dates falling within [days] of [now], soonest first.
List<UpcomingDate> upcomingDates(List<FavoriteContact> favorites, DateTime now, {int days = 30}) {
  final until = DateTime(now.year, now.month, now.day + days);
  return [
    for (final contact in favorites)
      for (final date in contact.importantDates ?? const <ImportantDate>[])
        if (!date.nextOccurrence(now).isAfter(until))
          UpcomingDate(contact, date, date.nextOccurrence(now)),
  ]..sort((a, b) => a.occurrence.compareTo(b.occurrence));
}

/// The dates falling on the calendar day [day], past or future. Skips days
/// before the date first happened, e.g. a birthday before birth.
List<UpcomingDate> datesOn(List<FavoriteContact> favorites, DateTime day) => [
      for (final contact in favorites)
        for (final date in contact.importantDates ?? const <ImportantDate>[])
          if (DateUtils.isSameDay(date.nextOccurrence(day), day) && day.year >= (date.year ?? 0))
            UpcomingDate(contact, date, date.nextOccurrence(day)),
    ];

/// The nearest [limit] reminders still to come. Capped because iOS keeps only
/// 64 pending notifications for the whole app, and check-up reminders can use
/// 38; the rest are booked as these pass, whenever the app is opened.
List<DateReminder> planDateReminders(
  List<FavoriteContact> favorites,
  DateTime now, {
  int limit = 10,
}) {
  final reminders = <DateReminder>[];
  for (final contact in favorites) {
    for (final date in contact.importantDates ?? const <ImportantDate>[]) {
      final next = date.nextOccurrence(now);
      final following = date.nextOccurrence(DateTime(next.year, next.month, next.day + 1));
      for (final daysBefore in {0, date.remindDaysBefore}) {
        for (final day in [next, following]) {
          final fireAt = DateTime(
            day.year,
            day.month,
            day.day - daysBefore,
            NotificationService.checkupReminderHour,
          );
          if (!fireAt.isAfter(now)) continue;
          reminders.add(DateReminder(UpcomingDate(contact, date, day), daysBefore, fireAt));
          break;
        }
      }
    }
  }
  reminders.sort((a, b) => a.fireAt.compareTo(b.fireAt));
  return reminders.take(limit).toList();
}

/// Turns the dates saved on a phone contact into [ImportantDate]s.
List<ImportantDate> importantDatesFrom(Contact contact) => [
      for (final event in contact.events)
        ImportantDate(
          label: switch (event.label.label) {
            EventLabel.birthday => ImportantDate.birthday,
            EventLabel.anniversary => ImportantDate.anniversary,
            _ => event.label.customLabel ?? 'Important date',
          },
          month: event.month,
          day: event.day,
          // Some address books store "no year" as a placeholder such as 1604.
          year: (event.year ?? 0) < 1900 ? null : event.year,
        ),
    ];

/// Reads a contact's dates from the phone, without asking for permission.
/// Null when contacts can't be read.
Future<List<ImportantDate>?> readContactDates(String contactId) async {
  try {
    if (!await FlutterContacts.permissions.has(PermissionType.read)) return null;
    final contact = await FlutterContacts.get(contactId, properties: {ContactProperty.event});
    return contact == null ? const [] : importantDatesFrom(contact);
  } catch (e) {
    debugPrint('Could not read contact dates: $e');
    return null;
  }
}

/// Fills in dates from the phone's contacts for favorites that have none yet,
/// and keeps the nearest reminders booked.
class ImportantDatesService {
  final FavoriteCacheService _favorites;
  final NotificationService _notifications;
  StreamSubscription<List<FavoriteContact>>? _subscription;
  final _checkedForDates = <String>{};
  Future<void> _queue = Future.value();
  String? _lastSignature;

  ImportantDatesService(this._favorites, this._notifications);

  void start() {
    _subscription ??= _favorites.watchFavorites().listen(
      _enqueue,
      onError: (Object e) => debugPrint('ImportantDatesService: $e'),
    );
  }

  /// Books reminders that came within reach since the last change.
  Future<void> refresh() async => _enqueue(await _favorites.getAllFavorites());

  // One at a time: each run cancels the previous bookings before making its own.
  void _enqueue(List<FavoriteContact> favorites) {
    _queue = _queue.then((_) => _sync(favorites)).catchError((Object e) {
      _lastSignature = null; // retry on the next change
      debugPrint('ImportantDatesService: $e');
    });
  }

  Future<void> _sync(List<FavoriteContact> favorites) async {
    await _importMissing(favorites);

    final reminders = planDateReminders(favorites, DateTime.now());
    final signature = [
      for (final r in reminders) '${r.fireAt}/${r.upcoming.contact.id}/${r.upcoming.title}/${r.upcoming.milestone}',
    ].join('|');
    if (signature == _lastSignature) return;
    await _notifications.replaceDateReminders(reminders);
    _lastSignature = signature;
  }

  /// Saving what it finds updates the stream, which books the reminders.
  Future<void> _importMissing(List<FavoriteContact> favorites) async {
    _checkedForDates.retainAll(favorites.map((f) => f.id));
    for (final favorite in favorites) {
      if (favorite.importantDates != null || _checkedForDates.contains(favorite.id)) continue;
      final dates = await readContactDates(favorite.id);
      if (dates == null) return;
      _checkedForDates.add(favorite.id);
      if (dates.isEmpty) continue;

      final current = await _favorites.getFavoriteById(favorite.id);
      if (current != null && current.importantDates == null) {
        await _favorites.addFavorite(current.copyWith(importantDates: dates));
      }
    }
  }

  void dispose() => _subscription?.cancel();
}

final importantDatesServiceProvider = Provider<ImportantDatesService>((ref) {
  final service = ImportantDatesService(
    ref.watch(favoriteCacheServiceProvider),
    NotificationService(),
  );
  ref.onDispose(service.dispose);
  return service;
});
