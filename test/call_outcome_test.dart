import 'dart:convert';

import 'package:dartz/dartz.dart' show Either, Right;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vivapro/core/enums/call_frequency.dart';
import 'package:vivapro/core/enums/priority.dart';
import 'package:vivapro/core/failures/failure.dart';
import 'package:vivapro/core/services/interaction_tracker.dart';
import 'package:vivapro/core/services/notification_service.dart';
import 'package:vivapro/features/activity/data/models/activity_log.dart';
import 'package:vivapro/features/activity/domain/call_notes.dart';
import 'package:vivapro/features/activity/domain/repositories/activity_repository.dart';
import 'package:vivapro/features/activity/presentation/bloc/activity_bloc.dart';
import 'package:vivapro/features/activity/presentation/widgets/call_outcome_sheet.dart';
import 'package:vivapro/features/contacts/data/favorite_cache_service.dart';
import 'package:vivapro/features/contacts/data/favorite_contact.dart';
import 'package:vivapro/features/schedule_call/data/schedule_cache_service.dart';
import 'package:vivapro/features/schedule_call/data/schedule_call.dart';
import 'package:vivapro/features/schedule_call/dom/schedule_call_manager.dart';

class FakeFavorites extends Fake implements FavoriteCacheService {
  final saved = <String, FavoriteContact>{};

  @override
  Future<void> addFavorite(FavoriteContact favorite) async => saved[favorite.id] = favorite;

  @override
  Future<FavoriteContact?> getFavoriteById(String id) async => saved[id];
}

class FakeActivities extends Fake implements ActivityRepository {
  final logs = <int, ActivityLog>{};

  @override
  Future<Either<Failure, int>> logActivity(ActivityLog activity) async {
    if (!logs.containsKey(activity.id)) activity.id = logs.length + 1;
    logs[activity.id] = activity;
    return Right(activity.id);
  }

  @override
  Future<Either<Failure, ActivityLog?>> getActivity(int id) async => Right(logs[id]);

  @override
  Future<Either<Failure, void>> deleteActivity(int id) async {
    logs.remove(id);
    return const Right(null);
  }

  @override
  Future<Either<Failure, List<ActivityLog>>> getActivities() async => Right(logs.values.toList());
}

class FakeSchedules extends Fake implements ScheduleCacheService {
  final saved = <ScheduleCall>[];

  @override
  Future<Either<Failure, String>> scheduleCall(ScheduleCall schedule) async {
    saved.add(schedule);
    return const Right('');
  }
}

class FakeNotifications extends Fake implements NotificationService {
  @override
  Future<void> scheduleCallNotification(ScheduleCall call) async {}
}

void main() {
  late FakeFavorites favorites;
  late FakeActivities activities;
  late InteractionTracker tracker;
  final lastWeek = DateTime.now().subtract(const Duration(days: 7));

  FavoriteContact ada({DateTime? last}) => FavoriteContact(
        id: 'ada',
        priority: CallPriority.medium,
        callFrequency: CallFrequency.weekly,
        lastInteractionAt: last,
        contactDetailsJson: jsonEncode(const Contact(id: 'ada', displayName: 'Ada').toJson()),
      );

  setUp(() {
    favorites = FakeFavorites();
    activities = FakeActivities();
    tracker = InteractionTracker(favorites, activities);
  });

  Future<int> save(int? id, {required bool answered, String? note}) async =>
      (await tracker.saveCallOutcome(
        activityId: id,
        contactId: 'ada',
        contactName: 'Ada',
        answered: answered,
        note: note,
      ))
          .getOrElse(() => fail('not saved'));

  group('saveCallOutcome', () {
    test('no answer puts back the previous contact date', () async {
      favorites.saved['ada'] = ada(last: lastWeek);
      final id = await tracker.recordInteraction('ada');
      expect(favorites.saved['ada']!.lastInteractionAt!.isAfter(lastWeek), isTrue);

      await save(id, answered: false);
      expect(favorites.saved['ada']!.lastInteractionAt!.isAtSameMomentAs(lastWeek), isTrue);
      expect(activities.logs.values.single.isUnanswered, isTrue);
    });

    test('no answer on a first call leaves the contact never contacted', () async {
      favorites.saved['ada'] = ada();
      await save(await tracker.recordInteraction('ada'), answered: false);
      expect(favorites.saved['ada']!.lastInteractionAt, isNull);
    });

    test('no answer does not undo contact made since', () async {
      favorites.saved['ada'] = ada(last: lastWeek);
      final first = await tracker.recordInteraction('ada');
      await Future<void>.delayed(const Duration(milliseconds: 2));
      await tracker.recordInteraction('ada');
      final latest = favorites.saved['ada']!.lastInteractionAt;

      await save(first, answered: false);
      expect(favorites.saved['ada']!.lastInteractionAt, latest);
    });

    test('talking keeps the contact date, and the note updates the same log', () async {
      favorites.saved['ada'] = ada(last: lastWeek);
      final id = await tracker.recordInteraction('ada');
      await save(id, answered: true);
      await save(id, answered: true, note: ' New job ');

      final log = activities.logs.values.single;
      expect((log.answered, log.notes), (true, 'New job'));
      expect(favorites.saved['ada']!.lastInteractionAt, log.timestamp);
    });

    test('creates one log for a contact that is not a favorite', () async {
      final id = await save(null, answered: true);
      await save(id, answered: true, note: 'Hi');
      expect(activities.logs.values.single.notes, 'Hi');
    });
  });

  test('discardCall removes the log and restores the contact date', () async {
    favorites.saved['ada'] = ada(last: lastWeek);
    await tracker.discardCall(await tracker.recordInteraction('ada'));
    expect(activities.logs, isEmpty);
    expect(favorites.saved['ada']!.lastInteractionAt!.isAtSameMomentAs(lastWeek), isTrue);
  });

  test('conversationNotes keeps real notes for that contact only', () {
    ActivityLog log(String contactId, String? notes) => ActivityLog(
          contactId: contactId,
          contactName: contactId,
          type: ActivityType.call,
          timestamp: DateTime(2026),
          notes: notes,
        );
    final notes = conversationNotes([
      log('ada', 'They called me'),
      log('ada', 'New job'),
      log('ada', '  '),
      log('ada', null),
      log('ben', 'Moved house'),
    ], 'ada');
    expect(notes.map((l) => l.notes), ['New job']);
  });

  test('retryTimes offers this evening only while it is well ahead', () {
    expect(retryTimes(DateTime(2026, 12, 31, 10)).map((r) => r.time), [
      DateTime(2026, 12, 31, 11),
      DateTime(2026, 12, 31, 18),
      DateTime(2027, 1, 1, 10),
    ]);
    expect(retryTimes(DateTime(2026, 12, 31, 17)).map((r) => r.label), ['In 1 hour', 'Tomorrow']);
  });

  test('new schedules get their own ids instead of replacing each other', () async {
    final schedules = FakeSchedules();
    final manager = ScheduleCallManager(local: schedules, notifications: FakeNotifications());
    ScheduleCall call() => ScheduleCall.create(
          id: '',
          contact: const Contact(id: 'ada', displayName: 'Ada'),
          date: DateTime(2027),
          time: const TimeOfDay(hour: 10, minute: 0),
          note: '',
        );
    await manager.scheduleCall(call());
    await Future<void>.delayed(const Duration(milliseconds: 1));
    await manager.scheduleCall(call());
    expect(schedules.saved.map((s) => s.id).toSet(), hasLength(2));
    expect(schedules.saved.map((s) => s.id), isNot(contains('')));
  });

  group('CallOutcomeSheet', () {
    late FakeSchedules schedules;

    Future<void> open(WidgetTester tester) async {
      schedules = FakeSchedules();
      favorites.saved['ada'] = ada(last: lastWeek);
      final id = await tracker.recordInteraction('ada');
      await tester.pumpWidget(ProviderScope(
        overrides: [
          interactionTrackerProvider.overrideWithValue(tracker),
          scheduleCallManagerProvider.overrideWithValue(
            ScheduleCallManager(local: schedules, notifications: FakeNotifications()),
          ),
        ],
        child: BlocProvider(
          create: (_) => ActivityBloc(activities),
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    builder: (_) => CallOutcomeSheet(
                      contactId: 'ada',
                      contactName: 'Ada',
                      activityId: id,
                      favorite: favorites.saved['ada'],
                    ),
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    testWidgets('saves a note after talking', (tester) async {
      await open(tester);
      await tester.tap(find.text('We talked'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'New job');
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(activities.logs.values.single.notes, 'New job');
      expect(find.byType(CallOutcomeSheet), findsNothing);
    });

    testWidgets('offers a reminder after no answer', (tester) async {
      await open(tester);
      await tester.tap(find.text('No answer'));
      await tester.pumpAndSettle();
      expect(activities.logs.values.single.answered, isFalse);
      await tester.tap(find.textContaining('Tomorrow'));
      await tester.pumpAndSettle();
      expect(schedules.saved.single.note, 'Try Ada again');
      expect(find.byType(CallOutcomeSheet), findsNothing);
    });
  });
}
