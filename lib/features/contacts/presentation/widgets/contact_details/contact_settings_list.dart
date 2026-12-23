import 'package:eva_icons_flutter/eva_icons_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_contacts/models/contact/contact.dart';
import 'package:intl/intl.dart';
import 'package:vivapro/core/extensions/capitalization.dart';
import 'package:vivapro/core/services/relationship_state_engine.dart';
import 'package:vivapro/core/utils/format_date.dart';
import 'package:vivapro/features/contacts/data/favorite_contact.dart';
import 'package:vivapro/features/contacts/presentation/pages/add_favorite_page.dart';
import 'package:vivapro/features/schedule_call/data/schedule_call.dart';
import 'package:vivapro/features/schedule_call/presentation/pages/schedule_call_page.dart';
import 'package:vivapro/widgets/app_controls.dart';

/// Tiles for the next call and, for favorites, how they're kept up with.
class ContactSettingsList extends StatelessWidget {
  final Contact contact;
  final FavoriteContact? favorite;
  final List<ScheduleCall> scheduledCalls;

  const ContactSettingsList({
    super.key,
    required this.contact,
    this.favorite,
    this.scheduledCalls = const [],
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final favorite = this.favorite;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        Text(
          'Settings & Reminders',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
        if (favorite == null)
          _nextCallTile(context, now)
        else ...[
          _TilePair(
            _nextCallTile(context, now),
            _SettingTile(
              icon: EvaIcons.repeatOutline,
              label: 'Frequency',
              value: favorite.callFrequency.name.capitalize(),
              onTap: () => _edit(context, FavoriteScrollSection.frequency),
            ),
          ),
          _TilePair(
            _SettingTile(
              icon: EvaIcons.flashOutline,
              label: 'Priority',
              value: favorite.priority.name.capitalize(),
              onTap: () => _edit(context, FavoriteScrollSection.priority),
            ),
            _datesTile(context, favorite, now),
          ),
        ],
      ],
    );
  }

  /// Opens the planned call, or scheduling when there is none.
  Widget _nextCallTile(BuildContext context, DateTime now) {
    final planned = scheduledCalls
        .where((c) => c.contact.id == contact.id && c.fullDateTime.isAfter(now))
        .toList()
      ..sort((a, b) => a.fullDateTime.compareTo(b.fullDateTime));
    final next = planned.firstOrNull;

    return _SettingTile(
      icon: EvaIcons.bellOutline,
      label: 'Next call',
      value: next == null
          ? _expectedCall(now)
          : '${DateFunctions.formatDay(next.date, now)}, ${DateFunctions.formatTime(next.time)}',
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => ScheduleCallPage(contact: contact, scheduleCall: next)),
      ),
    );
  }

  /// When a call is due going by the favorite's frequency.
  String _expectedCall(DateTime now) {
    if (favorite == null) return 'Not planned';
    final state = RelationshipStateEngine.calculateState(favorite!);
    if (state == RelationshipState.overdue || state == RelationshipState.neverContacted) {
      return 'Today';
    }
    return DateFunctions.formatDay(RelationshipStateEngine.getNextCallDate(favorite!), now);
  }

  /// Shows the nearest date; the rest are behind the tap.
  Widget _datesTile(BuildContext context, FavoriteContact favorite, DateTime now) {
    final dates = [...?favorite.importantDates]
      ..sort((a, b) => a.nextOccurrence(now).compareTo(b.nextOccurrence(now)));
    final nearest = dates.firstOrNull;
    return _SettingTile(
      icon: EvaIcons.giftOutline,
      label: switch (dates.length) {
        0 => 'Important dates',
        1 => nearest!.label,
        final count => '${nearest!.label} + ${count - 1} more',
      },
      value: nearest == null
          ? 'Add a date'
          : DateFormat('MMM d').format(DateTime(2000, nearest.month, nearest.day)),
      onTap: () => _edit(context, FavoriteScrollSection.dates),
    );
  }

  void _edit(BuildContext context, FavoriteScrollSection section) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AddFavoritePage(
          contact: contact,
          favoriteContact: favorite,
          initialScrollSection: section,
        ),
      ),
    );
  }
}

/// Two tiles side by side, as tall as the taller one.
class _TilePair extends StatelessWidget {
  final Widget first;
  final Widget second;
  const _TilePair(this.first, this.second);

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [Expanded(child: first), Expanded(child: second)],
      ),
    );
  }
}

class _SettingTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;
  const _SettingTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppIconTile(icon),
              const SizedBox(height: 12),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
