import 'package:dartz/dartz.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vivapro/core/failures/failure.dart';
import 'package:vivapro/core/services/google_drive_service.dart';
import 'package:vivapro/core/services/notification_service.dart';
import 'package:vivapro/features/backup/data/backup_service.dart';
import 'package:vivapro/features/contacts/data/favorite_cache_service.dart';

import 'dart:developer' as developer;

class BackupWorker {
  final GoogleDriveBackupService _googleDriveService;
  final BackupService _backupService;
  final NotificationService _notificationService;

  BackupWorker(this._googleDriveService, this._backupService, this._notificationService);

  /// Manual backup ("Backup Now"): may show the Google sign-in sheet.
  Future<Either<Failure, String>> backupAll() async {
    try {
      await _googleDriveService.backup(interactive: true);
      await _backupService.setLastBackupTime(DateTime.now());
      return right('Backup successful');
    } on DriveNotSignedInException {
      return left(Failure('Sign in to Google to back up your data'));
    } catch (e) {
      developer.log('Backup failed: $e', name: 'BackupWorker');
      return left(Failure(e.toString()));
    }
  }

  /// Automatic backup when the app goes to the background.
  ///
  /// Returns `right(null)` when it was skipped (backup disabled, or no Google
  /// account signed in silently) so nothing is reported to the user.
  Future<Either<Failure, String?>> autoBackup() async {
    if (!await _backupService.isBackupEnabled()) return right(null);
    try {
      await _googleDriveService.backup(interactive: false);
      await _backupService.setLastBackupTime(DateTime.now());
      return right('Backup successful');
    } on DriveNotSignedInException {
      return right(null);
    } catch (e) {
      developer.log('Automatic backup failed: $e', name: 'BackupWorker');
      return left(Failure(e.toString()));
    }
  }

  Future<Either<Failure, String>> restoreAll() async {
    try {
      final schedules = await _googleDriveService.restore();
      // Restored schedules have no reminders booked on this device yet.
      for (final call in schedules) {
        await _notificationService.scheduleCallNotification(call);
      }
      return right('Restore successful');
    } on DriveNotSignedInException {
      return left(Failure('Sign in to Google to restore your data'));
    } catch (e) {
      developer.log('Restore failed: $e', name: 'BackupWorker');
      return left(Failure(e.toString()));
    }
  }
}

final backupWorkerProvider = Provider<BackupWorker>((ref) {
  final isar = ref.watch(isarProvider);
  return BackupWorker(
    GoogleDriveBackupService(isar),
    ref.watch(backupServiceProvider),
    NotificationService(),
  );
});
