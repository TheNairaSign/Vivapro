import 'dart:convert';
import 'dart:io';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:extension_google_sign_in_as_googleapis_auth/extension_google_sign_in_as_googleapis_auth.dart';
import 'package:vivapro/features/contacts/data/favorite_contact.dart';
import 'package:vivapro/features/schedule_call/data/schedule_call.dart';
import 'package:isar/isar.dart';

/// Thrown when there is no Google account to back up to or restore from.
class DriveNotSignedInException implements Exception {
  @override
  String toString() => 'Not signed in to Google Drive';
}

/// Thrown instead of replacing the Drive copy with an empty one.
class NothingToBackUpException implements Exception {}

/// Thrown when the Google account has no backup to restore.
class NoBackupFoundException implements Exception {}

class GoogleDriveBackupService {
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: [drive.DriveApi.driveAppdataScope],
  );

  final Isar isar;

  GoogleDriveBackupService(this.isar);

  Future<GoogleSignInAccount?> signIn() async {
    return await _googleSignIn.signIn();
  }

  /// Returns an authenticated Drive client. When [interactive] is false only a
  /// silent sign-in is attempted, so automatic backups never show sign-in UI.
  Future<drive.DriveApi> _driveApi({required bool interactive}) async {
    final account = interactive
        ? await _googleSignIn.signIn()
        : await _googleSignIn.signInSilently();
    if (account == null) throw DriveNotSignedInException();

    final client = await _googleSignIn.authenticatedClient();
    if (client == null) throw DriveNotSignedInException();

    return drive.DriveApi(client);
  }

  Future<void> backup({bool interactive = true}) async {
    // 1. Collect data
    final favorites = await isar.favoriteContacts.where().findAll();
    final schedules = await isar.scheduleCalls.where().findAll();
    if (favorites.isEmpty && schedules.isEmpty) throw NothingToBackUpException();

    final driveApi = await _driveApi(interactive: interactive);

    final backupData = {
      'version': 1,
      'timestamp': DateTime.now().toIso8601String(),
      'favorites': favorites.map((f) => f.toJson()).toList(),
      'schedules': schedules.map((s) => s.toJson()).toList(),
    };

    // 2. Serialize and compress
    final jsonString = jsonEncode(backupData);
    final bytes = utf8.encode(jsonString);
    final compressedBytes = gzip.encode(bytes);

    // 3. Upload to Google Drive (App Data Folder)
    final file = drive.File();
    file.name = 'vivapro_backup.json.gz';
    file.parents = ['appDataFolder'];

    final media = drive.Media(
      Stream.value(compressedBytes),
      compressedBytes.length,
      contentType: 'application/gzip',
    );

    // Check if file already exists
    final fileList = await driveApi.files.list(
      spaces: 'appDataFolder',
      q: "name = 'vivapro_backup.json.gz'",
    );

    if (fileList.files != null && fileList.files!.isNotEmpty) {
      // Update existing
      await driveApi.files.update(
        file,
        fileList.files!.first.id!,
        uploadMedia: media,
      );
    } else {
      // Create new
      await driveApi.files.create(
        file,
        uploadMedia: media,
      );
    }
  }

  /// Replaces local favorites and schedules with the Drive backup. Returns the
  /// schedules before and after, so callers can swap their reminders.
  Future<({List<ScheduleCall> removed, List<ScheduleCall> restored})> restore() async {
    final driveApi = await _driveApi(interactive: true);

    final fileList = await driveApi.files.list(
      spaces: 'appDataFolder',
      q: "name = 'vivapro_backup.json.gz'",
    );

    if (fileList.files == null || fileList.files!.isEmpty) {
      throw NoBackupFoundException();
    }

    final fileId = fileList.files!.first.id!;
    final media = await driveApi.files.get(
      fileId,
      downloadOptions: drive.DownloadOptions.fullMedia,
    ) as drive.Media;

    final List<int> dataBytes = [];
    await media.stream.listen((data) {
      dataBytes.addAll(data);
    }).asFuture();

    final decompressedBytes = gzip.decode(dataBytes);
    final jsonString = utf8.decode(decompressedBytes);
    final backupData = jsonDecode(jsonString);

    // Parse everything before touching the local DB, so a malformed backup
    // fails without wiping local data.
    final List favoritesJson = backupData['favorites'];
    final List schedulesJson = backupData['schedules'];
    final favorites = favoritesJson.map((f) => FavoriteContact.fromJson(f)).toList();
    final schedules = schedulesJson.map((s) => ScheduleCall.fromJson(s)).toList();

    // 4. Rehydrate Local DB
    final removed = await isar.scheduleCalls.where().findAll();
    await isar.writeTxn(() async {
      await isar.favoriteContacts.clear();
      await isar.scheduleCalls.clear();
      await isar.favoriteContacts.putAll(favorites);
      await isar.scheduleCalls.putAll(schedules);
    });

    return (removed: removed, restored: schedules);
  }
}
