import 'package:eva_icons_flutter/eva_icons_flutter.dart';
import 'package:flutter/material.dart';
import 'package:vivapro/core/extensions/capitalization.dart';
import 'package:vivapro/features/activity/data/models/activity_log.dart';
import 'package:vivapro/widgets/app_controls.dart';

/// White card listing [logs], used for a contact's recent and full history.
class ActivityLogCard extends StatelessWidget {
  final List<ActivityLog> logs;

  /// The text at the end of each row, e.g. "4:23 AM".
  final String Function(ActivityLog log) timeText;

  const ActivityLogCard({super.key, required this.logs, required this.timeText});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          for (final (i, log) in logs.indexed) ...[
            if (i > 0)
              Divider(
                height: 1,
                indent: 72,
                endIndent: 16,
                color: colors.onSurface.withValues(alpha: 0.06),
              ),
            ActivityLogItem(log: log, timeText: timeText(log)),
          ],
        ],
      ),
    );
  }
}

class ActivityLogItem extends StatelessWidget {
  final ActivityLog log;
  final String timeText;
  const ActivityLogItem({super.key, required this.log, required this.timeText});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
    );
    final (title, icon) = _describe(log);
    final seconds = log.durationSeconds ?? 0;
    final note = log.notes?.trim() ?? '';

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: note.isEmpty ? CrossAxisAlignment.center : CrossAxisAlignment.start,
        spacing: 14,
        children: [
          AppIconTile(icon, color: log.isUnanswered ? theme.colorScheme.error : null),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ),
                    Text(timeText, style: muted),
                  ],
                ),
                if (seconds > 0) Text(_formatDuration(seconds), style: muted),
                if (note.isNotEmpty) _Note(note),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static (String, IconData) _describe(ActivityLog log) => switch (log.type) {
        ActivityType.call when log.isUnanswered => (
            log.isIncoming ? 'Missed Call' : 'No Answer',
            EvaIcons.phoneMissedOutline,
          ),
        ActivityType.call when log.isIncoming => ('Incoming Call', EvaIcons.phoneCallOutline),
        ActivityType.call => ('Outgoing Call', EvaIcons.phoneOutline),
        ActivityType.message => (
            log.isIncoming ? 'Incoming Message' : 'Outgoing Message',
            EvaIcons.messageSquareOutline,
          ),
        ActivityType.meeting => (log.type.name.capitalize(), EvaIcons.peopleOutline),
        ActivityType.other => (log.type.name.capitalize(), EvaIcons.edit2Outline),
      };

  static String _formatDuration(int seconds) =>
      seconds < 60 ? '${seconds}s' : '${seconds ~/ 60}m ${seconds % 60}s';
}

class _Note extends StatelessWidget {
  final String text;
  const _Note(this.text);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(text, style: theme.textTheme.bodySmall),
    );
  }
}
