import 'package:flutter/material.dart';
import 'package:vivapro/features/activity/data/models/activity_log.dart';

/// One-tap entries in the "Log Interaction" sheet. Their label is stored as the
/// log's note.
const quickLogResponses = <Map<String, dynamic>>[
  {'icon': Icons.coffee, 'label': 'Met for coffee', 'type': ActivityType.meeting},
  {'icon': Icons.phone_callback, 'label': 'They called me', 'type': ActivityType.call},
  {'icon': Icons.restaurant, 'label': 'Had lunch together', 'type': ActivityType.meeting},
  {'icon': Icons.message, 'label': 'Sent a message', 'type': ActivityType.message},
  {'icon': Icons.celebration, 'label': 'Celebrated together', 'type': ActivityType.meeting},
  {'icon': Icons.handshake, 'label': 'Business meeting', 'type': ActivityType.meeting},
];

/// The logs whose notes are worth reading before calling [contactId] again, in
/// the order given. Leaves out one-tap entries, which would otherwise push the
/// user's own words out of view.
List<ActivityLog> conversationNotes(Iterable<ActivityLog> logs, String contactId) {
  final quickLabels = {for (final r in quickLogResponses) r['label']};
  return logs.where((log) {
    final note = log.notes?.trim() ?? '';
    return log.contactId == contactId && note.isNotEmpty && !quickLabels.contains(note);
  }).toList();
}

/// Suggested times to call back after nobody picked up.
List<({String label, DateTime time})> retryTimes(DateTime now) => [
      (label: 'In 1 hour', time: now.add(const Duration(hours: 1))),
      if (now.hour < 16) (label: 'This evening', time: DateTime(now.year, now.month, now.day, 18)),
      (label: 'Tomorrow', time: DateTime(now.year, now.month, now.day + 1, 10)),
    ];
