import 'package:flutter/material.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vivapro/core/services/google_drive_service.dart';
import 'package:vivapro/core/services/notification_service.dart';
import 'package:vivapro/features/backup/data/backup_service.dart';
import 'package:vivapro/features/backup/data/backup_worker.dart';
import 'package:vivapro/features/schedule_call/data/schedule_call.dart';

ScheduleCall call(String id) => ScheduleCall.create(
      id: id,
      contact: const Contact(id: 'kate', displayName: 'Kate Bell'),
      date: DateTime(2030),
      time: const TimeOfDay(hour: 10, minute: 0),
      note: '',
    );

class FakeDrive extends Fake implements GoogleDriveBackupService {
  int backups = 0;
  Exception? error;

  @override
  Future<void> backup({bool interactive = true}) async {
    if (error != null) throw error!;
    backups++;
  }

  @override
  Future<({List<ScheduleCall> removed, List<ScheduleCall> restored})> restore() async {
    if (error != null) throw error!;
    return (removed: [call('old')], restored: [call('new')]);
  }
}

class FakeNotifications extends Fake implements NotificationService {
  final cancelled = <int>[];
  final booked = <String>[];

  @override
  Future<void> cancelNotification(int id) async => cancelled.add(id);

  @override
  Future<void> scheduleCallNotification(ScheduleCall call) async => booked.add(call.id);
}

void main() {
  late FakeDrive drive;
  late FakeNotifications notifications;
  late BackupWorker worker;

  setUp(() {
    SharedPreferences.setMockInitialValues({'backupEnabled': true});
    drive = FakeDrive();
    notifications = FakeNotifications();
    worker = BackupWorker(drive, BackupService(), notifications);
  });

  String? error(result) => result.fold((l) => l.message as String, (_) => null);

  test('automatic backup waits for a first backup made by hand', () async {
    await worker.autoBackup();
    expect(drive.backups, 0);

    await worker.backupAll();
    await worker.autoBackup();
    expect(drive.backups, 2);
  });

  test('automatic backup stays off when disabled', () async {
    await worker.backupAll();
    await BackupService().disableBackup();
    await worker.autoBackup();
    expect(drive.backups, 1);
  });

  test('restoring swaps the reminders and allows automatic backups', () async {
    await worker.restoreAll();
    expect(notifications.cancelled, ['old'.hashCode]);
    expect(notifications.booked, ['new']);

    await worker.autoBackup();
    expect(drive.backups, 1);
  });

  test('failures read as plain messages', () async {
    drive.error = NothingToBackUpException();
    expect(error(await worker.backupAll()), contains('Add a favorite'));
    drive.error = NoBackupFoundException();
    expect(error(await worker.restoreAll()), contains('no Reach backup'));
    drive.error = Exception('PlatformException(...)');
    expect(error(await worker.backupAll()), isNot(contains('Exception')));
    expect(await BackupService().getLastBackupTime(), isNull);
  });
}
