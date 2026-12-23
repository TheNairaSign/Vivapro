import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:vivapro/features/activity/data/repositories/activity_repository_impl.dart';

/// What the user last talked about with a contact, to read before calling.
/// Takes no space when there are no notes.
class LastTimeCard extends ConsumerWidget {
  final String contactId;
  final int maxNotes;
  final EdgeInsetsGeometry margin;

  const LastTimeCard({
    super.key,
    required this.contactId,
    this.maxNotes = 1,
    this.margin = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notes = ref.watch(conversationNotesProvider(contactId)).valueOrNull ?? const [];
    if (notes.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      margin: margin,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            theme.colorScheme.primary.withValues(alpha: 0.1),
            theme.colorScheme.primary.withValues(alpha: 0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.colorScheme.primary.withValues(alpha: 0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Text(
            'Last time you talked',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.primary,
            ),
          ),
          for (final log in notes.take(maxNotes))
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  log.notes!.trim(),
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium,
                ),
                Text(
                  DateFormat('MMM d, y').format(log.timestamp),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
