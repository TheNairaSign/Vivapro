import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vivapro/core/services/notification_service.dart';
import 'package:vivapro/core/services/relationship_state_engine.dart';
import 'package:vivapro/features/contacts/data/favorite_cache_service.dart';
import 'package:vivapro/features/contacts/data/favorite_contact.dart';

/// One repeating reminder: a weekday (1 = Monday … 7 = Sunday) or a day of the
/// month (1–31), and everyone whose check-up falls on it.
@immutable
class CheckupSlot {
  final int? weekday;
  final int? monthDay;
  final List<FavoriteContact> contacts;

  const CheckupSlot.weekly(int this.weekday, this.contacts) : monthDay = null;
  const CheckupSlot.monthly(int this.monthDay, this.contacts) : weekday = null;

  /// Stable, distinct notification id per slot.
  int get notificationId => weekday != null ? 7100 + weekday! : 7200 + monthDay!;
}

/// Groups calendar-anchored favorites (weekly / monthly / custom) by check-up
/// day. One notification per day rather than per contact keeps the total at
/// 38 at most, well under iOS's 64 pending-notification limit.
List<CheckupSlot> buildCheckupSlots(List<FavoriteContact> favorites) {
  final byWeekday = <int, List<FavoriteContact>>{};
  final byMonthDay = <int, List<FavoriteContact>>{};
  for (final contact in favorites) {
    final (weekdays, monthDays) = RelationshipStateEngine.checkupDays(contact);
    for (final d in weekdays.toSet()) {
      byWeekday.putIfAbsent(d, () => []).add(contact);
    }
    for (final d in monthDays.toSet()) {
      byMonthDay.putIfAbsent(d, () => []).add(contact);
    }
  }
  return [
    for (final e in byWeekday.entries) CheckupSlot.weekly(e.key, e.value),
    for (final e in byMonthDay.entries) CheckupSlot.monthly(e.key, e.value),
  ]..sort((a, b) => a.notificationId.compareTo(b.notificationId));
}

/// Keeps repeating check-up-day notifications in step with the favorites in
/// Isar. Rebooks only when a schedule-relevant field changes, so recording a
/// call (which updates `lastInteractionAt`) doesn't touch notifications.
class CheckupReminderService {
  final FavoriteCacheService _favorites;
  final NotificationService _notifications;
  StreamSubscription<List<FavoriteContact>>? _subscription;
  String? _lastSignature;

  CheckupReminderService(this._favorites, this._notifications);

  void start() {
    _subscription ??= _favorites.watchFavorites().listen(
      _sync,
      onError: (Object e) => debugPrint('CheckupReminderService: $e'),
    );
  }

  Future<void> _sync(List<FavoriteContact> favorites) async {
    final slots = buildCheckupSlots(favorites);
    final signature = _signature(slots);
    if (signature == _lastSignature) return;
    _lastSignature = signature;

    try {
      await _notifications.replaceCheckupReminders(slots);
    } catch (e) {
      _lastSignature = null; // retry on the next change
      debugPrint('CheckupReminderService: failed to book reminders: $e');
    }
  }

  static String _signature(List<CheckupSlot> slots) => [
        for (final s in slots)
          '${s.notificationId}:${s.contacts.map((c) => '${c.id}/${c.contactDetails.displayName}').join(',')}',
      ].join('|');

  void dispose() => _subscription?.cancel();
}

final checkupReminderServiceProvider = Provider<CheckupReminderService>((ref) {
  final service = CheckupReminderService(
    ref.watch(favoriteCacheServiceProvider),
    NotificationService(),
  );
  ref.onDispose(service.dispose);
  return service;
});
