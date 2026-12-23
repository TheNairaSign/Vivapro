import 'package:flutter/material.dart';
import 'package:flutter_contacts/models/contact/contact.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vivapro/features/activity/presentation/widgets/last_time_card.dart';
import 'package:vivapro/features/contacts/data/favorite_cache_service.dart';
import 'package:vivapro/features/contacts/data/favorite_contact.dart';
import 'package:vivapro/features/contacts/presentation/widgets/contact_details/contact_action_buttons.dart';
import 'package:vivapro/features/contacts/presentation/widgets/contact_details/contact_history_section.dart';
import 'package:vivapro/features/contacts/presentation/widgets/contact_details/contact_profile_header.dart';
import 'package:vivapro/features/contacts/presentation/widgets/contact_details/contact_relationship_health.dart';
import 'package:vivapro/features/contacts/presentation/pages/add_favorite_page.dart';
import 'package:vivapro/features/contacts/presentation/widgets/contact_details/contact_settings_list.dart';
import 'package:vivapro/features/schedule_call/presentation/bloc/schedule_call_bloc.dart';
import 'package:vivapro/features/schedule_call/presentation/bloc/schedule_call_event.dart';
import 'package:vivapro/widgets/custom_back_button.dart';
import 'package:vivapro/core/services/insight_generator.dart';

class ContactDetailsPage extends ConsumerStatefulWidget {
  final Contact contact;
  final FavoriteContact? favoriteContact;
  const ContactDetailsPage(this.contact, {super.key, this.favoriteContact});

  @override
  ConsumerState<ContactDetailsPage> createState() => _ContactDetailsPageState();
}

class _ContactDetailsPageState extends ConsumerState<ContactDetailsPage> {
  @override
  Widget build(BuildContext context) {
    // Watch if this contact is a favorite
    final favoritesAsync = ref.watch(favoritesStreamProvider);
    final schedulesAsync = ref.watch(scheduledCallsStreamProvider);
    
    // The saved favorite, so edits show on return; the one passed in only
    // stands in until favorites have loaded.
    final favorites = favoritesAsync.value;
    final currentFavorite = favorites == null
        ? widget.favoriteContact
        : favorites.where((f) => f.id == widget.contact.id).firstOrNull;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        elevation: 0,
        leading: CustomBackButton(),
        title: Text(
          'Contact',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => AddFavoritePage(
                    contact: widget.contact,
                    favoriteContact: currentFavorite,
                  ),
                ),
              );
            },
            child: Text(
              'Edit',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        children: [
          const SizedBox(height: 15),
          ContactProfileHeader(contact: widget.contact, tag: currentFavorite?.tag),
          const SizedBox(height: 15),
          ContactActionButtons(contact: widget.contact),
          const SizedBox(height: 15),
          if (widget.contact.id != null)
            LastTimeCard(
              contactId: widget.contact.id!,
              maxNotes: 2,
              margin: const EdgeInsets.only(bottom: 15),
            ),
          if (currentFavorite != null) ...[
            ContactRelationshipHealth(favorite: currentFavorite),
            const SizedBox(height: 15),
          ],
          ContactSettingsList(
            contact: widget.contact, 
            favorite: currentFavorite,
            scheduledCalls: schedulesAsync.asData?.value ?? [],
          ),
          const SizedBox(height: 15),
          ContactHistorySection(contact: widget.contact, favorite: currentFavorite),
          const SizedBox(height: 100),
        ],
      ),
    );
  }
}

// Stream provider for favorites if not already defined
final favoritesStreamProvider = StreamProvider<List<FavoriteContact>>((ref) {
  return ref.watch(favoriteCacheServiceProvider).watchFavorites();
});
