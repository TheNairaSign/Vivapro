import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vivapro/core/services/important_dates_service.dart';
import 'package:vivapro/core/services/navigator_service.dart';
import 'package:vivapro/core/services/pending_call_service.dart';
import 'package:vivapro/features/activity/presentation/widgets/call_outcome_sheet.dart';
import 'package:vivapro/features/backup/bloc/backup_bloc.dart';
import 'package:vivapro/features/backup/bloc/backup_event.dart';
import 'package:vivapro/features/contacts/data/favorite_cache_service.dart';

class LifecycleManager extends ConsumerStatefulWidget {
  final Widget child;
  const LifecycleManager({super.key, required this.child});

  @override
  ConsumerState<LifecycleManager> createState() => _LifecycleManagerState();
}

class _LifecycleManagerState extends ConsumerState<LifecycleManager> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Only `paused` (actually backgrounded): `inactive` also fires for the
    // notification shade, app switcher, incoming calls, etc.
    if (state == AppLifecycleState.paused) {
      context.read<BackupBloc>().add(AutoBackupEvent());
    } else if (state == AppLifecycleState.resumed) {
      _handleAppResumed();
    }
  }

  /// How long after placing a call to still ask about it. Long enough for the
  /// call itself, since returning to the app is usually what ends it.
  static const _askWithin = Duration(hours: 2);

  Future<void> _handleAppResumed() async {
    ref.read(importantDatesServiceProvider).refresh();

    final pendingCallService = PendingCallService();
    final pendingCall = await pendingCallService.getPendingCall();
    if (pendingCall == null) return;
    await pendingCallService.clearPendingCall();

    final placedAt = DateTime.fromMillisecondsSinceEpoch(pendingCall['timestamp']);
    if (DateTime.now().difference(placedAt) > _askWithin) return;

    final String contactId = pendingCall['contactId'];
    final favorite = await ref.read(favoriteCacheServiceProvider).getFavoriteById(contactId);
    final name = favorite?.contactDetails.displayName ??
        (await FlutterContacts.get(contactId))?.displayName;
    final navContext = navigatorKey.currentContext;
    if (name == null || navContext == null || !navContext.mounted) return;

    showModalBottomSheet(
      context: navContext,
      isScrollControlled: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => CallOutcomeSheet(
        contactId: contactId,
        contactName: name,
        activityId: pendingCall['activityId'],
        favorite: favorite,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}
