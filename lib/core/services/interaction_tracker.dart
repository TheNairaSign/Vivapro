import 'package:dartz/dartz.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vivapro/core/failures/failure.dart';
import 'package:vivapro/core/services/pending_call_service.dart';
import 'package:vivapro/features/activity/data/models/activity_log.dart';
import 'package:vivapro/features/activity/data/repositories/activity_repository_impl.dart';
import 'package:vivapro/features/activity/domain/repositories/activity_repository.dart';
import 'package:vivapro/features/contacts/data/favorite_cache_service.dart';
import 'package:vivapro/features/contacts/data/favorite_contact.dart';

/// Service responsible for tracking interactions with favorite contacts
/// This is the primary method for updating lastInteractionAt timestamps
class InteractionTracker {
  final FavoriteCacheService _favoriteCache;
  final ActivityRepository _activityRepository;

  InteractionTracker(
    this._favoriteCache,
    this._activityRepository,
  );

  Future<int?> recordInteraction(String contactId) async {
    final now = DateTime.now();
    int? activityId;

    try {
      // Get the favorite and update it
      final favorite = await _favoriteCache.getFavoriteById(contactId);
      if (favorite != null) {
        final updatedFavorite = favorite.copyWith(
          lastInteractionAt: now,
          updatedAt: now,
        );
        await _favoriteCache.addFavorite(updatedFavorite);

        // Log the activity
        final activity = ActivityLog.create(
          favorite: favorite,
          type: ActivityType.call,
          timestamp: now,
        );
        final result = await _activityRepository.logActivity(activity);
        activityId = result.fold((_) => null, (id) => id);
      }
      return activityId;
    } catch (e) {
      print('Error recording interaction: $e');
      return null;
    }
  }

  /// Records a call that is about to be placed and remembers it, so the user is
  /// asked how it went when they come back to the app.
  Future<void> recordOutgoingCall(String contactId) async {
    final activityId = await recordInteraction(contactId);
    await PendingCallService().setPendingCall(contactId, activityId: activityId);
  }

  /// Saves how a call went and returns its log's id. An unanswered call no
  /// longer counts as contact: `lastInteractionAt` goes back to what it was.
  ///
  /// [activityId] is the log made when the call was placed; without one (the
  /// contact isn't a favorite) a new log is created.
  Future<Either<Failure, int>> saveCallOutcome({
    required int? activityId,
    required String contactId,
    required String contactName,
    required bool answered,
    String? note,
  }) async {
    final log = await _findLog(activityId);
    final trimmed = note?.trim() ?? '';
    final saved = await _activityRepository.logActivity(
      (log ??
              ActivityLog(
                contactId: contactId,
                contactName: contactName,
                type: ActivityType.call,
                timestamp: DateTime.now(),
              ))
          .copyWith(answered: answered, notes: trimmed.isEmpty ? null : trimmed),
    );
    if (saved.isRight() && !answered && log != null) await _undoInteraction(log);
    return saved;
  }

  /// Removes a call that was never actually placed.
  Future<void> discardCall(int? activityId) async {
    final log = await _findLog(activityId);
    if (log == null) return;
    await _undoInteraction(log);
    await _activityRepository.deleteActivity(log.id);
  }

  Future<ActivityLog?> _findLog(int? id) async {
    if (id == null) return null;
    return (await _activityRepository.getActivity(id)).fold((_) => null, (log) => log);
  }

  /// Puts back the `lastInteractionAt` from before [log], whose favorite
  /// snapshot was taken then. Does nothing if there was contact since.
  Future<void> _undoInteraction(ActivityLog log) async {
    final favorite = await _favoriteCache.getFavoriteById(log.contactId);
    final last = favorite?.lastInteractionAt;
    if (favorite == null || last == null || !last.isAtSameMomentAs(log.timestamp)) return;

    final previous = log.favoriteContact?.lastInteractionAt;
    await _favoriteCache.addFavorite(favorite.copyWith(
      lastInteractionAt: previous,
      clearLastInteraction: previous == null,
      updatedAt: DateTime.now(),
    ));
  }

  /// Record an interaction for a specific favorite contact object
  Future<int?> recordInteractionForContact(FavoriteContact contact) async {
    return await recordInteraction(contact.id);
  }

  /// Manually set the last interaction time (useful for importing call history)
  Future<void> setLastInteraction(
    String contactId,
    DateTime interactionTime,
  ) async {
    try {
      final favorite = await _favoriteCache.getFavoriteById(contactId);
      if (favorite != null) {
        final updatedFavorite = favorite.copyWith(
          lastInteractionAt: interactionTime,
          updatedAt: DateTime.now(),
        );
        await _favoriteCache.addFavorite(updatedFavorite);
      }
    } catch (e) {
      print('Error setting last interaction: $e');
    }
  }

  /// Get the last interaction time for a contact
  Future<DateTime?> getLastInteraction(String contactId) async {
    try {
      final favorite = await _favoriteCache.getFavoriteById(contactId);
      return favorite?.lastInteractionAt;
    } catch (e) {
      print('Error getting last interaction: $e');
      return null;
    }
  }
}

/// Provider for the interaction tracker
final interactionTrackerProvider = Provider<InteractionTracker>((ref) {
  final favoriteCache = ref.watch(favoriteCacheServiceProvider);
  final activityRepository = ref.watch(activityRepositoryProvider);
  return InteractionTracker(favoriteCache, activityRepository);
});
