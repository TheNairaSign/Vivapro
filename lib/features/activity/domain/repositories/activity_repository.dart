import 'package:dartz/dartz.dart';
import 'package:vivapro/core/failures/failure.dart';
import 'package:vivapro/features/activity/data/models/activity_log.dart';

abstract class ActivityRepository {
  Future<Either<Failure, List<ActivityLog>>> getActivities();
  /// The log with [id], or null if it no longer exists.
  Future<Either<Failure, ActivityLog?>> getActivity(int id);

  /// Saves [activity], replacing any log with the same id.
  Future<Either<Failure, int>> logActivity(ActivityLog activity);
  Future<Either<Failure, void>> deleteActivity(int id);
  Stream<List<ActivityLog>> watchActivities();
}
