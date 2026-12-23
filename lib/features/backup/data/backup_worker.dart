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

  static const _driveFailure =
      Failure("Couldn't reach Google Drive. Check your connection and try again.");

  /// Manual backup ("Backup Now"): may show the Google sign-in sheet.
  Future<Either<Failure, String>> backupAll() async {
    try {
      await _googleDriveService.backup(interactive: true);
      await _backupService.setLastBackupTime(DateTime.now());
      return right('Backup successful');
    } on DriveNotSignedInException {
      return left(Failure('Sign in to Google to back up your data'));
    } on NothingToBackUpException {
      return left(Failure('Add a favorite or plan a call first'));
    } catch (e) {
      developer.log('Backup failed: $e', name: 'BackupWorker');
      return left(_driveFailure);
    }
  }

  /// Automatic backup when the app goes to the background.
  ///
  /// Returns `right(null)` when it was skipped (backup disabled, nothing to
  /// save, or no Google account signed in silently) so nothing is reported to
  /// the user. Also skipped until this phone has been backed up or restored by
  /// hand: a new phone must not replace the old one's backup by itself.
  Future<Either<Failure, String?>> autoBackup() async {
    if (!await _backupService.isBackupEnabled()) return right(null);
    if (await _backupService.getLastBackupTime() == null) return right(null);
    try {
      await _googleDriveService.backup(interactive: false);
      await _backupService.setLastBackupTime(DateTime.now());
      return right('Backup successful');
    } on DriveNotSignedInException {
      return right(null);
    } on NothingToBackUpException {
      return right(null);
    } catch (e) {
      developer.log('Automatic backup failed: $e', name: 'BackupWorker');
      return left(_driveFailure);
    }
  }

  Future<Either<Failure, String>> restoreAll() async {
    try {
      final (:removed, :restored) = await _googleDriveService.restore();
      for (final call in removed) {
        await _notificationService.cancelNotification(call.id.hashCode);
      }
      // Restored schedules have no reminders booked on this device yet.
      for (final call in restored) {
        await _notificationService.scheduleCallNotification(call);
      }
      // This phone now matches the backup, so automatic backups may continue.
      await _backupService.setLastBackupTime(DateTime.now());
      return right('Restore successful');
    } on DriveNotSignedInException {
      return left(Failure('Sign in to Google to restore your data'));
    } on NoBackupFoundException {
      return left(Failure('This Google account has no Reach backup'));
    } catch (e) {
      developer.log('Restore failed: $e', name: 'BackupWorker');
      return left(_driveFailure);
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
