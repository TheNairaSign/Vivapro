import 'dart:convert';

import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vivapro/core/enums/call_frequency.dart';
import 'package:vivapro/core/enums/contact_tags.dart';
import 'package:vivapro/core/enums/priority.dart';
import 'package:vivapro/features/contacts/data/add_favorites_provider.dart';
import 'package:vivapro/features/contacts/data/favorite_contact.dart';
import 'package:vivapro/features/contacts/presentation/providers/favorite_filter_provider.dart';

FavoriteContact contact(String id, {CallPriority priority = CallPriority.low, ContactTags? tag}) {
  return FavoriteContact(
    id: id,
    priority: priority,
    callFrequency: CallFrequency.weekly,
    contactDetailsJson: jsonEncode(Contact(id: id, displayName: id).toJson()),
    tag: tag,
  );
}

void main() {
  test('tag survives copies and the JSON used for backups', () {
    final ada = contact('ada', tag: ContactTags.family);
    expect(ada.copyWith(priority: CallPriority.high).tag, ContactTags.family);

    final json = jsonDecode(jsonEncode(ada.toJson())) as Map<String, dynamic>;
    expect(FavoriteContact.fromJson(json).tag, ContactTags.family);
    expect(FavoriteContact.fromMap('ada', ada.toMap()).tag, ContactTags.family);
  });

  test('backups made before tags existed still load', () {
    final json = jsonDecode(jsonEncode(contact('ada').toJson())) as Map<String, dynamic>..remove('tag');
    expect(FavoriteContact.fromJson(json).tag, isNull);
  });

  test('filters by tag or frequency and pins high priority first', () {
    final favorites = [
      contact('ada', tag: ContactTags.family),
      contact('ben', tag: ContactTags.work),
      contact('cy', tag: ContactTags.family, priority: CallPriority.high),
      contact('dee'),
    ];
    List<String> ids(String filter) => visibleFavorites(favorites, filter).map((f) => f.id).toList();

    expect(ids('All'), ['cy', 'ada', 'ben', 'dee']);
    expect(ids('Family'), ['cy', 'ada']);
    expect(ids('Weekly'), ['cy', 'ada', 'ben', 'dee']);
    expect(ids('Friends'), isEmpty);
  });

  test('tapping the selected tag clears it', () {
    final provider = AddFavoritesProvider()..initialize(tag: ContactTags.work);
    provider.toggleTag(ContactTags.family);
    expect(provider.tag, ContactTags.family);
    provider.toggleTag(ContactTags.family);
    expect(provider.tag, isNull);
  });
}
