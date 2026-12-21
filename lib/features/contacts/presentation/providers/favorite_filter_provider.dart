import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vivapro/core/enums/call_frequency.dart';
import 'package:vivapro/core/enums/contact_tags.dart';
import 'package:vivapro/core/enums/priority.dart';
import 'package:vivapro/core/extensions/capitalization.dart';
import 'package:vivapro/features/contacts/data/favorite_contact.dart';

class FavoriteFilterNotifier extends Notifier<String> {
  @override
  String build() {
    return 'All';
  }

  void setFilter(String filter) {
    state = filter;
  }
}

final favoriteFilterProvider = NotifierProvider<FavoriteFilterNotifier, String>(FavoriteFilterNotifier.new);

/// Filter labels, in display order: everything, then frequencies, then tags.
final List<String> favoriteFilters = [
  'All',
  for (final f in CallFrequency.values) f.name.capitalize(),
  for (final t in ContactTags.values) t.name.capitalize(),
];

/// Favorites matching [filter] (one of [favoriteFilters]), with higher-priority
/// contacts first and the original order kept within each priority.
List<FavoriteContact> visibleFavorites(List<FavoriteContact> favorites, String filter) {
  final name = filter.toLowerCase();
  final matching = favorites.where(
    (f) => filter == 'All' || f.callFrequency.name == name || f.tag?.name == name,
  );
  return [
    for (final priority in CallPriority.values)
      ...matching.where((f) => f.priority == priority),
  ];
}
