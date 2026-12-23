import 'dart:convert';

import 'package:dartz/dartz.dart' show Either, Right;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vivapro/core/enums/call_frequency.dart';
import 'package:vivapro/core/enums/contact_tags.dart';
import 'package:vivapro/core/enums/priority.dart';
import 'package:vivapro/features/activity/data/repositories/activity_repository_impl.dart';
import 'package:vivapro/core/services/interaction_tracker.dart';
import 'package:vivapro/core/utils/call_modal.dart';
import 'package:vivapro/core/failures/failure.dart';
import 'package:vivapro/features/activity/data/models/activity_log.dart';
import 'package:vivapro/features/activity/domain/history_groups.dart';
import 'package:vivapro/features/activity/domain/repositories/activity_repository.dart';
import 'package:vivapro/features/activity/presentation/bloc/activity_bloc.dart';
import 'package:vivapro/features/contacts/data/favorite_contact.dart';
import 'package:vivapro/features/contacts/presentation/pages/contact_history_page.dart';
import 'package:vivapro/features/contacts/data/important_date.dart';
import 'package:vivapro/features/contacts/presentation/widgets/contact_details/contact_profile_header.dart';
import 'package:vivapro/features/contacts/presentation/widgets/contact_details/contact_settings_list.dart';
import 'package:vivapro/features/contacts/presentation/widgets/favorite_filter_chips.dart';
import 'package:vivapro/features/contacts/presentation/widgets/favorite_tile.dart';
import 'package:vivapro/features/schedule_call/data/schedule_call.dart';

class FakeTracker extends Fake implements InteractionTracker {}

class FakeActivities extends Fake implements ActivityRepository {
  final List<ActivityLog> logs;
  FakeActivities(this.logs);

  @override
  Future<Either<Failure, List<ActivityLog>>> getActivities() async => Right(logs);
}

ActivityLog log(DateTime time, {bool? answered, String? notes, String id = 'kate'}) => ActivityLog(
      contactId: id,
      contactName: id,
      type: ActivityType.call,
      timestamp: time,
      answered: answered,
      notes: notes,
    );

const kate = Contact(id: 'kate', displayName: 'Kate Bell');

FavoriteContact favorite({List<ImportantDate>? dates, ContactTags? tag, DateTime? last}) =>
    FavoriteContact(
      id: 'kate',
      priority: CallPriority.medium,
      callFrequency: CallFrequency.daily,
      tag: tag,
      lastInteractionAt: last,
      importantDates: dates,
      contactDetailsJson: jsonEncode(kate.toJson()),
    );

void main() {
  // A narrow phone with large text, where overflows would show.
  Future<void> pump(WidgetTester tester, Widget child) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        interactionTrackerProvider.overrideWithValue(FakeTracker()),
        conversationNotesProvider.overrideWith((ref, id) => Stream.value(const [])),
      ],
      child: MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.4)),
          child: child!,
        ),
        home: Scaffold(body: SingleChildScrollView(child: child)),
      ),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('settings tiles show the planned call and nearest date', (tester) async {
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    ScheduleCall call(DateTime date) => ScheduleCall.create(
          id: '$date',
          contact: kate,
          date: date,
          time: const TimeOfDay(hour: 10, minute: 0),
          note: '',
        );
    await pump(
      tester,
      ContactSettingsList(
        contact: kate,
        favorite: favorite(dates: [
          ImportantDate(label: 'Graduation', month: tomorrow.month, day: tomorrow.day),
          ImportantDate(
            month: DateTime.now().subtract(const Duration(days: 2)).month,
            day: DateTime.now().subtract(const Duration(days: 2)).day,
          ),
        ]),
        scheduledCalls: [call(tomorrow.add(const Duration(days: 5))), call(tomorrow)],
      ),
    );
    expect(find.text('Tomorrow, 10:00 AM'), findsOneWidget);
    expect(find.text('Graduation + 1 more'), findsOneWidget);
    expect(find.text('Daily'), findsOneWidget);
    expect(find.byType(Switch), findsNothing);
  });

  testWidgets('contacts that are not favorites only get the next call tile', (tester) async {
    await pump(tester, const ContactSettingsList(contact: kate));
    expect(find.text('Not planned'), findsOneWidget);
    expect(find.text('Priority'), findsNothing);
  });

  testWidgets('favorite card describes the contact and has both actions', (tester) async {
    await pump(
      tester,
      Column(children: [
        const FilterChips(),
        FavoriteTile(
          favoriteContact: favorite(tag: ContactTags.values.first, last: DateTime.now()),
          isStarred: true,
        ),
        FavoriteTile(favoriteContact: favorite()),
      ]),
    );
    expect(find.textContaining('Called just now'), findsOneWidget);
    expect(find.text('Daily · Not called yet'), findsOneWidget);
    expect(find.text('Call'), findsNWidgets(2));
    expect(find.text('Remind'), findsNWidgets(2));
  });

  testWidgets('call sheet lists the number', (tester) async {
    await pump(
      tester,
      Consumer(
        builder: (context, ref, _) => TextButton(
          onPressed: () => showCallOptionsModal(
            context: context,
            ref: ref,
            phoneNumber: '(555) 564-8583',
            contactId: 'kate',
          ),
          child: const Text('open'),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('(555) 564-8583'), findsOneWidget);
    expect(find.text('WhatsApp'), findsOneWidget);
  });

  test('history is grouped into today, yesterday and months, newest first', () {
    final groups = groupHistory([
      log(DateTime(2025, 12, 30)),
      log(DateTime(2026, 1, 1, 9)),
      log(DateTime(2026, 1, 2, 8)),
      log(DateTime(2025, 12, 31, 23)),
      log(DateTime(2026, 1, 2, 10)),
    ], DateTime(2026, 1, 2, 12));
    expect(groups.map((g) => (g.title, g.logs.length)), [
      ('Today', 2),
      ('Yesterday', 1),
      ('December 2025', 2),
    ]);
    expect(groups.first.logs.first.timestamp.hour, 10);
  });

  testWidgets('history page sums up only this contact', (tester) async {
    final now = DateTime.now();
    final bloc = ActivityBloc(FakeActivities([
      log(now, answered: true, notes: 'New job'),
      log(now, answered: false),
      log(now, answered: true, id: 'someone else'),
    ]))
      ..add(LoadActivities());
    addTearDown(bloc.close);
    await pump(
      tester,
      BlocProvider.value(
        value: bloc,
        child: const SizedBox(height: 700, child: ContactHistoryPage(contact: kate)),
      ),
    );
    expect(find.text('Last in touch: Today'), findsOneWidget);
    expect(find.text('2'), findsOneWidget); // calls
    expect(find.text('1'), findsOneWidget); // no answer
    expect(find.text('New job'), findsOneWidget);
    expect(find.text('No Answer'), findsOneWidget);
  });

  testWidgets('contact header shows the real circle and phone label', (tester) async {
    Contact withLabel(Label<PhoneLabel> label) => Contact(
          id: 'kate',
          displayName: 'Kate Bell',
          phones: [Phone(number: '1', label: label)],
        );
    await pump(
      tester,
      Column(children: [
        ContactProfileHeader(
          contact: withLabel(const Label(PhoneLabel.workFax)),
          tag: ContactTags.family,
        ),
        ContactProfileHeader(
          contact: withLabel(const Label(PhoneLabel.custom, 'a very long label someone typed in by hand')),
        ),
      ]),
    );
    expect(find.text('Family'), findsOneWidget);
    expect(find.text('Work fax'), findsOneWidget);
    expect(find.text('CLOSE FRIEND'), findsNothing);
  });
}
