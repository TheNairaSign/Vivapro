import 'package:eva_icons_flutter/eva_icons_flutter.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:vivapro/features/contacts/data/add_favorites_provider.dart';
import 'package:vivapro/features/contacts/data/important_date.dart';
import 'package:vivapro/features/contacts/presentation/widgets/favorites/important_date_sheet.dart';
import 'package:vivapro/widgets/app_controls.dart';

/// Birthdays and other yearly dates on the add/edit favorite page.
class ImportantDatesSection extends StatelessWidget {
  const ImportantDatesSection({super.key});

  Future<void> _edit(BuildContext context, {int? index}) async {
    final provider = context.read<AddFavoritesProvider>();
    final date = await showModalBottomSheet<ImportantDate>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => ImportantDateSheet(
        initial: index == null ? null : provider.importantDates![index],
      ),
    );
    if (date != null) provider.saveImportantDate(date, index: index);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AddFavoritesProvider>();
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(25),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          const AppSectionHeader(icon: EvaIcons.giftOutline, title: 'Important dates (optional)'),
          for (final (i, date) in (provider.importantDates ?? const <ImportantDate>[]).indexed)
            _DateRow(
              date: date,
              onTap: () => _edit(context, index: i),
              onRemove: () => provider.removeImportantDate(i),
            ),
          AppOutlinedButton(
            label: 'Add a date',
            icon: EvaIcons.plus,
            onPressed: () => _edit(context),
          ),
        ],
      ),
    );
  }
}

class _DateRow extends StatelessWidget {
  final ImportantDate date;
  final VoidCallback onTap;
  final VoidCallback onRemove;
  const _DateRow({required this.date, required this.onTap, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.6);
    return Material(
      color: theme.colorScheme.primary.withValues(alpha: 0.05),
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.only(left: 16, right: 4),
        title: Text(
          date.label,
          style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          describeImportantDate(date),
          style: theme.textTheme.bodySmall?.copyWith(color: muted),
        ),
        onTap: onTap,
        trailing: IconButton(
          tooltip: 'Remove ${date.label}',
          icon: Icon(EvaIcons.close, size: 18, color: muted),
          onPressed: onRemove,
        ),
      ),
    );
  }
}

/// "March 4, 1996 · also 3 days before".
String describeImportantDate(ImportantDate date) {
  // 2000 is a leap year, so 29 February survives.
  final shown = DateTime(date.year ?? 2000, date.month, date.day);
  return [
    DateFormat(date.year == null ? 'MMMM d' : 'MMMM d, y').format(shown),
    if (date.remindDaysBefore > 0) 'also ${earlyReminderLabel(date.remindDaysBefore)}',
  ].join(' · ');
}

String earlyReminderLabel(int days) => switch (days) {
      0 => 'On the day only',
      1 => '1 day before',
      7 => '1 week before',
      _ => '$days days before',
    };
