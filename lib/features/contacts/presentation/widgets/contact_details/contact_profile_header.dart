import 'package:eva_icons_flutter/eva_icons_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:vivapro/core/enums/contact_tags.dart';
import 'package:vivapro/core/extensions/capitalization.dart';
import 'package:vivapro/widgets/text_avatar.dart';

class ContactProfileHeader extends StatelessWidget {
  final Contact contact;


  /// The favorite's circle; null when none is set or it isn't a favorite.
  final ContactTags? tag;

  const ContactProfileHeader({super.key, required this.contact, this.tag});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Stack(
          children: [
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Theme.of(context).colorScheme.primary, width: 3),
              ),
              child: contact.photo != null ? CircleAvatar(
                radius: 45,
                backgroundImage: MemoryImage(contact.photo!.thumbnail!),
              ) : TextAvatar(name: contact.displayName ?? 'John Doe', radius: 45, textSize: 28),
            ),
            Positioned(
              bottom: 0,
              right: 12,
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: Colors.greenAccent,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    width: 3,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Text(
          contact.displayName ?? 'John Doe',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            if (tag != null)
              _HeaderTag(
                label: tag!.name.capitalize(),
                icon: EvaIcons.peopleOutline,
                color: Theme.of(context).colorScheme.primary,
              ),
            if (contact.phones.isNotEmpty)
              _HeaderTag(
                label: phoneLabelText(contact.phones.first.label),
                icon: EvaIcons.phoneOutline,
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
              ),
          ],
        ),
      ],
    );
  }
}

/// How the phone's contacts label a number, e.g. "Mobile" or "Work fax".
String phoneLabelText(Label<PhoneLabel> label) {
  final custom = label.customLabel?.trim() ?? '';
  return switch (label.label) {
    PhoneLabel.custom => custom.isEmpty ? 'Phone' : custom.capitalize(),
    PhoneLabel.iPhone => 'iPhone',
    PhoneLabel.appleWatch => 'Apple Watch',
    PhoneLabel.isdn || PhoneLabel.mms => label.label.name.toUpperCase(),
    PhoneLabel.ttyTdd => 'TTY/TDD',
    // "workFax" -> "Work fax"
    final other => other.name
        .replaceAllMapped(RegExp('[A-Z]'), (m) => ' ${m[0]!.toLowerCase()}')
        .capitalize(),
  };
}

class _HeaderTag extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  const _HeaderTag({required this.label, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          Icon(icon, size: 14, color: color),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
