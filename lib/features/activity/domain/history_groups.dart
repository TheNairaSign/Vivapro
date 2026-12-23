import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:vivapro/features/activity/data/models/activity_log.dart';

typedef HistoryGroup = ({String title, List<ActivityLog> logs});

/// Splits a contact's history, newest first, into "Today", "Yesterday" and then
/// one group per month.
List<HistoryGroup> groupHistory(Iterable<ActivityLog> logs, DateTime now) {
  final yesterday = DateTime(now.year, now.month, now.day - 1);
  String titleFor(DateTime time) {
    if (DateUtils.isSameDay(time, now)) return 'Today';
    if (DateUtils.isSameDay(time, yesterday)) return 'Yesterday';
    return DateFormat(time.year == now.year ? 'MMMM' : 'MMMM y').format(time);
  }

  final groups = <String, List<ActivityLog>>{};
  for (final log in [...logs]..sort((a, b) => b.timestamp.compareTo(a.timestamp))) {
    groups.putIfAbsent(titleFor(log.timestamp), () => []).add(log);
  }
  return [for (final MapEntry(:key, :value) in groups.entries) (title: key, logs: value)];
}
