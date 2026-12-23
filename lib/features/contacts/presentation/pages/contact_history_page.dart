import 'package:eva_icons_flutter/eva_icons_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_contacts/models/contact/contact.dart';
import 'package:intl/intl.dart';
import 'package:vivapro/core/utils/format_date.dart';
import 'package:vivapro/features/activity/data/models/activity_log.dart';
import 'package:vivapro/features/activity/domain/history_groups.dart';
import 'package:vivapro/features/activity/presentation/bloc/activity_bloc.dart';
import 'package:vivapro/features/activity/presentation/widgets/activity_log_item.dart';
import 'package:vivapro/features/contacts/presentation/widgets/favorite_avatar.dart';
import 'package:vivapro/widgets/app_controls.dart';
import 'package:vivapro/widgets/custom_back_button.dart';

/// Everything logged with one contact, grouped by day.
class ContactHistoryPage extends StatelessWidget {
  final Contact contact;

  const ContactHistoryPage({super.key, required this.contact});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        leading: const CustomBackButton(),
        title: Text(
          'Call History',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
      ),
      body: BlocBuilder<ActivityBloc, ActivityState>(
        builder: (context, state) {
          if (state is ActivityLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          final logs = state is ActivityLoaded
              ? state.activities.where((log) => log.contactId == contact.id).toList()
              : const <ActivityLog>[];
          return logs.isEmpty
              ? _EmptyHistory(name: contact.displayName ?? 'this contact')
              : _HistoryList(contact: contact, logs: logs);
        },
      ),
    );
  }
}

class _HistoryList extends StatelessWidget {
  final Contact contact;
  final List<ActivityLog> logs;
  const _HistoryList({required this.contact, required this.logs});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final groups = groupHistory(logs, now);
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
      itemCount: groups.length + 1,
      separatorBuilder: (_, _) => const SizedBox(height: 24),
      itemBuilder: (context, index) {
        if (index == 0) return _Summary(contact: contact, logs: logs, now: now);
        final group = groups[index - 1];
        // The heading already gives the day for these two.
        final isDay = group.title == 'Today' || group.title == 'Yesterday';
        final format = DateFormat(isDay ? 'h:mm a' : 'EEE d, h:mm a');
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Text(
              group.title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
            ActivityLogCard(logs: group.logs, timeText: (log) => format.format(log.timestamp)),
          ],
        );
      },
    );
  }
}

/// Who this is, how many calls, how many went unanswered, and the last contact.
class _Summary extends StatelessWidget {
  final Contact contact;
  final List<ActivityLog> logs;
  final DateTime now;
  const _Summary({required this.contact, required this.logs, required this.now});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reached = logs.where((l) => !l.isUnanswered).map((l) => l.timestamp).toList()..sort();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        spacing: 16,
        children: [
          Row(
            spacing: 16,
            children: [
              FavoriteAvatar(contact: contact, radius: 25),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(
                      contact.displayName ?? 'Unnamed contact',
                      style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      reached.isEmpty
                          ? 'Not in touch yet'
                          : 'Last in touch: ${DateFunctions.formatDay(reached.last, now)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Row(
            spacing: 12,
            children: [
              Expanded(
                child: _Stat(
                  label: 'Calls',
                  count: logs.where((l) => l.type == ActivityType.call).length,
                ),
              ),
              Expanded(
                child: _Stat(
                  label: 'No answer',
                  count: logs.where((l) => l.isUnanswered).length,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final int count;
  const _Stat({required this.label, required this.count});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$count', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyHistory extends StatelessWidget {
  final String name;
  const _EmptyHistory({required this.name});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            const AppIconTile(EvaIcons.clockOutline),
            Text(
              'No history yet',
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            Text(
              'Calls and notes with $name will show here.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
