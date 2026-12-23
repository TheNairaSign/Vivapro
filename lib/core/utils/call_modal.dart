import 'dart:io';
import 'package:eva_icons_flutter/eva_icons_flutter.dart';
import 'package:flutter/material.dart';
import 'package:ionicons/ionicons.dart';
import 'package:vivapro/core/utils/initiate_call.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vivapro/core/services/interaction_tracker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:vivapro/core/utils/whatsapp_launcher.dart';
import 'package:vivapro/features/activity/data/repositories/activity_repository_impl.dart';
import 'package:vivapro/features/activity/domain/call_notes.dart';
import 'package:vivapro/features/activity/presentation/widgets/last_time_card.dart';
import 'package:vivapro/widgets/app_controls.dart';

/// Calls a contact straight away, unless there are notes from last time: then
/// the call options open first, with the notes above them.
Future<void> callContact({
  required BuildContext context,
  required WidgetRef ref,
  required String phoneNumber,
  required String contactId,
}) async {
  final tracker = ref.read(interactionTrackerProvider);
  final logs = await ref.read(activityRepositoryProvider).getActivities();
  final hasNotes = logs.fold((_) => false, (l) => conversationNotes(l, contactId).isNotEmpty);

  if (hasNotes && context.mounted) {
    showCallOptionsModal(
      context: context,
      ref: ref,
      phoneNumber: phoneNumber,
      contactId: contactId,
    );
    return;
  }
  await tracker.recordOutgoingCall(contactId);
  final uri = Uri(scheme: 'tel', path: phoneNumber);
  if (await canLaunchUrl(uri)) await launchUrl(uri);
}

void showCallOptionsModal({
  required BuildContext context, 
  required WidgetRef ref, 
  required String phoneNumber,
  required String contactId,
}) {
  final interactionTracker = ref.read(interactionTrackerProvider);
  Future<void> callWith(Future<bool> Function() launch) async {
    Navigator.pop(context);
    if (await launch()) await interactionTracker.recordOutgoingCall(contactId);
  }

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            LastTimeCard(contactId: contactId, margin: const EdgeInsets.only(bottom: 8)),
            _CallOption(
              icon: EvaIcons.phoneOutline,
              title: 'Phone',
              subtitle: phoneNumber,
              onTap: () async {
                Navigator.pop(context);
                // Recorded first: the app may be in the background once it rings.
                await interactionTracker.recordOutgoingCall(contactId);
                await CallOptions.callWithPhone(phoneNumber);
              },
            ),
            const _OptionDivider(),
            _CallOption(
              icon: Ionicons.logoWhatsapp,
              title: 'WhatsApp',
              subtitle: 'Voice call',
              onTap: () => callWith(() async =>
                  await CallOptions.isWhatsAppInstalled(phoneNumber) &&
                  await WhatsAppLauncher.launch(
                    phoneNumber: phoneNumber,
                    action: WhatsAppAction.voiceCall,
                  )),
            ),
            if (Platform.isIOS) ...[
              const _OptionDivider(),
              _CallOption(
                icon: EvaIcons.videoOutline,
                title: 'FaceTime',
                subtitle: 'Video call',
                onTap: () => callWith(() => CallOptions.launchFaceTime(phoneNumber: phoneNumber)),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

class _CallOption extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  const _CallOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.6);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      leading: AppIconTile(icon),
      title: Text(title, style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.bold)),
      subtitle: Text(subtitle, style: theme.textTheme.bodySmall?.copyWith(color: muted)),
      trailing: Icon(EvaIcons.arrowIosForwardOutline, size: 18, color: muted),
      onTap: onTap,
    );
  }
}

/// Starts where the text does, under the icon tiles.
class _OptionDivider extends StatelessWidget {
  const _OptionDivider();

  @override
  Widget build(BuildContext context) => Divider(
        height: 1,
        indent: 66,
        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.06),
      );
}
