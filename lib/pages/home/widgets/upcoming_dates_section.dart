import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vivapro/core/services/important_dates_service.dart';
import 'package:vivapro/features/contacts/presentation/pages/contact_details_page.dart';
import 'package:vivapro/features/contacts/presentation/widgets/important_date_card.dart';

/// Favorites' birthdays and other dates in the next 30 days. Hidden when there
/// are none.
class UpcomingDatesSection extends ConsumerWidget {
  const UpcomingDatesSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favorites = ref.watch(favoritesStreamProvider).valueOrNull ?? const [];
    final now = DateTime.now();
    final upcoming = upcomingDates(favorites, now).take(3).toList();
    if (upcoming.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        Text(
          'Upcoming dates',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        for (final item in upcoming)
          ImportantDateCard(
            item: item,
            subtitle: [item.when(now), ?item.milestone].join(' · '),
          ),
      ],
    );
  }
}
