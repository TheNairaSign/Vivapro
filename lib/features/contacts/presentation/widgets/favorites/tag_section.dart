import 'package:eva_icons_flutter/eva_icons_flutter.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:vivapro/core/enums/contact_tags.dart';
import 'package:vivapro/core/extensions/capitalization.dart';
import 'package:vivapro/features/contacts/data/add_favorites_provider.dart';
import 'package:vivapro/widgets/app_controls.dart';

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
          const AppSectionHeader(icon: EvaIcons.peopleOutline, title: 'Circle (optional)'),
          const SizedBox(height: 24),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final tag in ContactTags.values)
                AppChoiceChip(
                  label: tag.name.capitalize(),
                  selected: favoritesProvider.tag == tag,
                  onTap: () => favoritesProvider.toggleTag(tag),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
