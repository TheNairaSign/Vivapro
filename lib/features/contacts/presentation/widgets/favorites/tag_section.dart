import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:vivapro/core/enums/contact_tags.dart';
import 'package:vivapro/core/extensions/capitalization.dart';
import 'package:vivapro/features/contacts/data/add_favorites_provider.dart';

/// Optional "circle" picker on the add/edit favorite page.
class TagSection extends StatelessWidget {
  const TagSection({super.key});

  @override
  Widget build(BuildContext context) {
    final favoritesProvider = context.watch<AddFavoritesProvider>();
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(25),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Circle (optional)',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 4,
            children: [
              for (final tag in ContactTags.values)
                ChoiceChip(
                  label: Text(tag.name.capitalize()),
                  selected: favoritesProvider.tag == tag,
                  onSelected: (_) => favoritesProvider.toggleTag(tag),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
