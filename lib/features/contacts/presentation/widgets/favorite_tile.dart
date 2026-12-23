import 'package:eva_icons_flutter/eva_icons_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vivapro/components/show_flushbar_custom.dart';
import 'package:vivapro/core/extensions/capitalization.dart';
import 'package:vivapro/core/utils/call_modal.dart';
import 'package:vivapro/core/utils/get_time_ago.dart';
import 'package:vivapro/features/contacts/data/favorite_cache_service.dart';
import 'package:vivapro/features/contacts/data/favorite_contact.dart';
import 'package:vivapro/features/contacts/presentation/widgets/favorite_avatar.dart';
import 'package:vivapro/features/schedule_call/presentation/pages/schedule_call_page.dart';
import 'package:vivapro/widgets/app_controls.dart';

/// A favorite on the "Keep in Touch" page, with its main actions.
class FavoriteTile extends ConsumerWidget {
  final FavoriteContact favoriteContact;
  final bool isStarred;

  const FavoriteTile({super.key, required this.favoriteContact, this.isStarred = false});

  Future<void> _call(BuildContext context, WidgetRef ref) async {
    final phones = favoriteContact.contactDetails.phones;
    if (phones.isEmpty) {
      showFlushbarCustom(context, 'No phone number', 'Add one to this contact to call them.');
      return;
    }
    await callContact(
      context: context,
      ref: ref,
      phoneNumber: phones.first.number,
      contactId: favoriteContact.id,
    );
  }

  void _remind(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ScheduleCallPage(contact: favoriteContact.contactDetails),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        spacing: 16,
        children: [
          Row(
            spacing: 16,
            children: [
              FavoriteAvatar(favorite: favoriteContact, radius: 25),
              Expanded(child: _FavoriteSummary(favoriteContact)),
              IconButton(
                tooltip: isStarred ? 'Remove from favorites' : 'Add to favorites',
                onPressed: () => ref
                    .read(favoriteCacheServiceProvider)
                    .toggleFavorite(isStarred, favoriteContact.contactDetails),
                icon: Icon(
                  isStarred ? Icons.star_rounded : Icons.star_outline_rounded,
                  color: Theme.of(context).colorScheme.tertiary,
                ),
              ),
            ],
          ),
          Row(
            spacing: 12,
            children: [
              Expanded(
                child: AppPrimaryButton(
                  label: 'Call',
                  icon: EvaIcons.phoneOutline,
                  height: 44,
                  onPressed: () => _call(context, ref),
                ),
              ),
              Expanded(
                child: AppOutlinedButton(
                  label: 'Remind',
                  icon: EvaIcons.bellOutline,
                  height: 44,
                  onPressed: () => _remind(context),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Name, then "Daily · Family · Called 5 mins ago".
class _FavoriteSummary extends StatelessWidget {
  final FavoriteContact favorite;
  const _FavoriteSummary(this.favorite);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final last = favorite.lastInteractionAt;
    final ago = last == null ? null : formatTimeAgo(last);
    // Keep "Dec 3" as it is, but not "Just now" or "Yesterday".
    final calledAt = switch (ago) {
      'Just now' || 'Yesterday' => ago!.toLowerCase(),
      _ => ago,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        Text(
          favorite.contactDetails.displayName ?? 'Unnamed contact',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.bold),
        ),
        Text(
          [
            favorite.callFrequency.name.capitalize(),
            ?favorite.tag?.name.capitalize(),
            calledAt == null ? 'Not called yet' : 'Called $calledAt',
          ].join(' · '),
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
          ),
        ),
      ],
    );
  }
}
