import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vivapro/core/services/relationship_state_engine.dart';
import 'package:vivapro/features/contacts/data/favorite_cache_service.dart';
import 'package:vivapro/features/contacts/data/favorite_contact.dart';
import 'package:vivapro/features/schedule_call/data/schedule_cache_service.dart';
import 'package:vivapro/features/schedule_call/data/schedule_call.dart';

/// Represents a generated insight about a favorite contact
class ContactInsight {
  final FavoriteContact contact;
  final String message;
  final RelationshipState state;
  final int? daysSinceLastInteraction;
  final InsightPriority priority;

  ContactInsight({
    required this.contact,
    required this.message,
    required this.state,
    this.daysSinceLastInteraction,
    required this.priority,
  });
}

enum InsightPriority {
  high,    // Overdue or never contacted
  medium,  // Approaching overdue
  low,     // On track
}

/// Service that generates insights from favorite contacts
/// Follows the rules from core.md:
/// - Max 1 insight per contact at a time
/// - Max 2-3 insights on home screen
/// - No guilt-based language
class InsightGenerator {
  final FavoriteCacheService _favoriteCache;

  InsightGenerator(this._favoriteCache);

  /// Generate insights for all favorite contacts
  /// Returns a stream of insights that updates when favorites change
  Stream<List<ContactInsight>> watchInsights() {
    return _favoriteCache.watchFavorites().map((favorites) {
      return _generateInsights(favorites);
    });
  }

  /// Generate insights from a list of favorite contacts
  List<ContactInsight> _generateInsights(List<FavoriteContact> favorites) {
    final insights = <ContactInsight>[];

    for (final contact in favorites) {
      final state = RelationshipStateEngine.calculateState(contact);
      
      // Only generate insights for contacts that need attention
      if (_shouldGenerateInsight(state)) {
        final insight = _createInsight(contact, state);
        insights.add(insight);
      }
    }

    // Sort by urgency, then user-assigned priority, and limit to top 3
    insights.sort((a, b) {
      final byUrgency = _comparePriority(a.priority, b.priority);
      if (byUrgency != 0) return byUrgency;
      return a.contact.priority.index.compareTo(b.contact.priority.index);
    });
    return insights.take(3).toList();
  }

  /// Determine if we should generate an insight for this state
  bool _shouldGenerateInsight(RelationshipState state) {
    return state == RelationshipState.overdue ||
           state == RelationshipState.neverContacted ||
           state == RelationshipState.approachingOverdue;
  }

  /// Create an insight for a contact
  ContactInsight _createInsight(
    FavoriteContact contact,
    RelationshipState state,
  ) {
    final message = RelationshipStateEngine.generateInsightMessage(contact);
    final daysSince = RelationshipStateEngine.getDaysSinceLastInteraction(contact);
    final priority = _getPriority(state);

    return ContactInsight(
      contact: contact,
      message: message,
      state: state,
      daysSinceLastInteraction: daysSince,
      priority: priority,
    );
  }

  /// Get priority level for a relationship state
  InsightPriority _getPriority(RelationshipState state) {
    switch (state) {
      case RelationshipState.overdue:
      case RelationshipState.neverContacted:
        return InsightPriority.high;
      case RelationshipState.approachingOverdue:
        return InsightPriority.medium;
      case RelationshipState.onTrack:
        return InsightPriority.low;
    }
  }

  /// Compare priorities for sorting (high priority first)
  int _comparePriority(InsightPriority a, InsightPriority b) {
    const priorityOrder = {
      InsightPriority.high: 0,
      InsightPriority.medium: 1,
      InsightPriority.low: 2,
    };
    return priorityOrder[a]!.compareTo(priorityOrder[b]!);
  }

  /// Get contacts that should be called today, filtered by those who have upcoming reminders
  Stream<List<FavoriteContact>> watchPeopleToCallToday(List<ScheduleCall> scheduledCalls) {
    return _favoriteCache.watchFavorites().map((favorites) {
      final now = DateTime.now();

      final filteredFavorites = favorites.where((contact) {
        // 1. Check if they SHOULD be called based on engine logic
        if (!RelationshipStateEngine.shouldCallToday(contact)) return false;

        // 2. Check if they have an upcoming reminder (future scheduled call)
        final hasUpcomingReminder = scheduledCalls.any((call) {
          final isSamePerson = call.contact.id == contact.contactDetails.id;
          final callDateTime = DateTime(
            call.date.year,
            call.date.month,
            call.date.day,
            call.time.hour,
            call.time.minute,
          );
          return isSamePerson && callDateTime.isAfter(now);
        });

        return !hasUpcomingReminder;
      }).toList();

      // Sort by priority
      return RelationshipStateEngine.sortByCallPriority(filteredFavorites);
    });
  }
}

/// Provider for the insight generator
final insightGeneratorProvider = Provider<InsightGenerator>((ref) {
  final favoriteCache = ref.watch(favoriteCacheServiceProvider);
  return InsightGenerator(favoriteCache);
});

/// Provider for watching insights
final insightsStreamProvider = StreamProvider<List<ContactInsight>>((ref) {
  final generator = ref.watch(insightGeneratorProvider);
  return generator.watchInsights();
});

/// Provider for watching scheduled calls stream
final scheduledCallsStreamProvider = StreamProvider<List<ScheduleCall>>((ref) {
  final cache = ref.watch(scheduleCacheServiceProvider);
  return cache.watchScheduledCalls();
});

/// Provider for watching people to call today
final peopleToCallTodayProvider = StreamProvider<List<FavoriteContact>>((ref) {
  final generator = ref.watch(insightGeneratorProvider);
  final schedulesAsync = ref.watch(scheduledCallsStreamProvider);
  final schedules = schedulesAsync.asData?.value ?? [];
  return generator.watchPeopleToCallToday(schedules);
});
