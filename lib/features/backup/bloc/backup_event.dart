abstract class BackupEvent {}

class InitiateBackupEvent extends BackupEvent {}

/// Fired when the app goes to the background; silent unless it fails.
class AutoBackupEvent extends BackupEvent {}

class RestoreBackupEvent extends BackupEvent {}

class CancelBackupEvent extends BackupEvent {}