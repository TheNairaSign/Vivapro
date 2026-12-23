import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vivapro/components/show_flushbar_custom.dart';
import 'package:vivapro/core/services/interaction_tracker.dart';
import 'package:vivapro/features/activity/domain/call_notes.dart';
import 'package:vivapro/features/activity/presentation/bloc/activity_bloc.dart';
import 'package:vivapro/features/contacts/data/favorite_contact.dart';
import 'package:vivapro/features/schedule_call/dom/schedule_call_use_case.dart';
import 'package:vivapro/widgets/app_controls.dart';
import 'package:vivapro/widgets/custom_text_field.dart';

enum _Step { ask, talked, noAnswer }

/// Shown when the user comes back from a call: did they talk, and about what?
///
/// The answer is saved as soon as it's tapped, so closing the sheet at the
/// follow-up step loses nothing but the note or reminder.
class CallOutcomeSheet extends ConsumerStatefulWidget {
  final String contactId;
  final String contactName;

  /// The log made when the call was placed, if any.
  final int? activityId;

  /// Null for contacts that aren't favorites; they get no "try again" reminder.
  final FavoriteContact? favorite;

  const CallOutcomeSheet({
    super.key,
    required this.contactId,
    required this.contactName,
    this.activityId,
    this.favorite,
  });

  @override
  ConsumerState<CallOutcomeSheet> createState() => _CallOutcomeSheetState();
}

class _CallOutcomeSheetState extends ConsumerState<CallOutcomeSheet> {
  final _noteController = TextEditingController();
  late int? _activityId = widget.activityId;
  _Step _step = _Step.ask;
  bool _busy = false;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<bool> _save({required bool answered, String? note}) async {
    if (_busy) return false;
    setState(() => _busy = true);
    final result = await ref.read(interactionTrackerProvider).saveCallOutcome(
          activityId: _activityId,
          contactId: widget.contactId,
          contactName: widget.contactName,
          answered: answered,
          note: note,
        );
    if (!mounted) return false;
    setState(() => _busy = false);
    return result.fold((failure) {
      showFlushbarCustom(context, 'Not saved', 'Please try again.');
      return false;
    }, (id) {
      _activityId = id;
      context.read<ActivityBloc>().add(LoadActivities());
      return true;
    });
  }

  Future<void> _talked() async {
    if (await _save(answered: true)) setState(() => _step = _Step.talked);
  }

  Future<void> _noAnswer() async {
    if (!await _save(answered: false)) return;
    if (widget.favorite == null) {
      _close();
    } else {
      setState(() => _step = _Step.noAnswer);
    }
  }

  Future<void> _saveNote() async {
    if (_noteController.text.trim().isEmpty ||
        await _save(answered: true, note: _noteController.text)) {
      _close();
    }
  }

  Future<void> _didNotCall() async {
    await ref.read(interactionTrackerProvider).discardCall(_activityId);
    if (!mounted) return;
    context.read<ActivityBloc>().add(LoadActivities());
    _close();
  }

  Future<void> _remindAt(DateTime time) async {
    if (_busy) return;
    setState(() => _busy = true);
    final saved = await ref.read(scheduleCallUseCase).setContactReminder(
          widget.favorite!,
          time,
          note: 'Try ${widget.contactName} again',
        );
    if (!mounted) return;
    setState(() => _busy = false);
    if (saved) {
      _close();
    } else {
      showFlushbarCustom(context, 'Not saved', 'Could not set the reminder.');
    }
  }

  void _close() {
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + MediaQuery.viewInsetsOf(context).bottom),
        child: switch (_step) {
          _Step.ask => _AskStep(
              name: widget.contactName,
              onTalked: _talked,
              onNoAnswer: _noAnswer,
              onDidNotCall: _didNotCall,
            ),
          _Step.talked => _NoteStep(controller: _noteController, onDone: _saveNote),
          _Step.noAnswer => _RetryStep(onPicked: _remindAt, onSkip: _close),
        },
      ),
    );
  }
}

class _AskStep extends StatelessWidget {
  final String name;
  final VoidCallback onTalked;
  final VoidCallback onNoAnswer;
  final VoidCallback onDidNotCall;

  const _AskStep({
    required this.name,
    required this.onTalked,
    required this.onNoAnswer,
    required this.onDidNotCall,
  });

  @override
  Widget build(BuildContext context) {
    return _StepLayout(
      title: 'Did you talk to $name?',
      children: [
        AppPrimaryButton(label: 'We talked', onPressed: onTalked),
        AppOutlinedButton(label: 'No answer', onPressed: onNoAnswer),
        TextButton(onPressed: onDidNotCall, child: const Text("I didn't call")),
      ],
    );
  }
}

class _NoteStep extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onDone;
  const _NoteStep({required this.controller, required this.onDone});

  @override
  Widget build(BuildContext context) {
    return _StepLayout(
      title: 'What did you talk about?',
      subtitle: "You'll see this before your next call.",
      children: [
        TextField(
          controller: controller,
          autofocus: true,
          minLines: 2,
          maxLines: 4,
          textCapitalization: TextCapitalization.sentences,
          decoration: appInputDecoration(context, hintText: 'New job, starts in March'),
        ),
        AppPrimaryButton(label: 'Done', onPressed: onDone),
      ],
    );
  }
}

class _RetryStep extends StatelessWidget {
  final ValueChanged<DateTime> onPicked;
  final VoidCallback onSkip;
  const _RetryStep({required this.onPicked, required this.onSkip});

  @override
  Widget build(BuildContext context) {
    return _StepLayout(
      title: 'Try again later?',
      subtitle: "This one won't count as catching up.",
      children: [
        for (final option in retryTimes(DateTime.now()))
          AppOutlinedButton(
            label: '${option.label}, ${MaterialLocalizations.of(context).formatTimeOfDay(
              TimeOfDay.fromDateTime(option.time),
            )}',
            onPressed: () => onPicked(option.time),
          ),
        TextButton(onPressed: onSkip, child: const Text('No reminder')),
      ],
    );
  }
}

class _StepLayout extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<Widget> children;
  const _StepLayout({required this.title, this.subtitle, required this.children});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Text(title, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
        if (subtitle != null) Text(
            subtitle!,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
        ...children,
      ],
    );
  }
}
