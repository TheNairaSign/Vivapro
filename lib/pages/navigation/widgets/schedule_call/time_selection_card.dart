import 'package:flutter/material.dart';
import 'package:vivapro/components/show_flushbar_custom.dart';
import 'package:vivapro/features/schedule_call/dom/call_times.dart';

class TimeSelectionCard extends StatefulWidget {
  final TimeOfDay selectedTime;
  final ValueChanged<TimeOfDay> onTimeSelected;

  /// The day the time is for. When given, times already passed can't be picked.
  final DateTime? date;

  const TimeSelectionCard({
    super.key,
    required this.selectedTime,
    required this.onTimeSelected,
    this.date,
  });

  @override
  State<TimeSelectionCard> createState() => _TimeSelectionCardState();
}

class _TimeSelectionCardState extends State<TimeSelectionCard> {
  final _slotKeys = List.generate(24 * 2, (_) => GlobalKey());

  @override
  void initState() {
    super.initState();
    _showSelectedSlot();
  }

  @override
  void didUpdateWidget(TimeSelectionCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!DateUtils.isSameDay(oldWidget.date, widget.date)) _showSelectedSlot();
  }

  bool _hasPassed(TimeOfDay time) =>
      widget.date != null && hasPassed(widget.date!, time, DateTime.now());

  /// Scrolls the row, not the page around it, to the chosen time.
  void _showSelectedSlot() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final time = widget.selectedTime;
      final slot = _slotKeys[time.hour * 2 + time.minute ~/ 30].currentContext;
      if (slot == null) return;
      Scrollable.of(slot).position.ensureVisible(slot.findRenderObject()!);
    });
  }

  Future<void> _pickExactTime() async {
    final picked = await showTimePicker(context: context, initialTime: widget.selectedTime);
    if (picked == null || !mounted) return;
    if (_hasPassed(picked)) {
      showFlushbarCustom(context, 'Pick a later time', '${picked.format(context)} has already passed today.');
      return;
    }
    widget.onTimeSelected(picked);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.access_time_rounded,
                    color: Theme.of(context).colorScheme.primary,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    "Set Time",
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              InkWell(
                onTap: _pickExactTime,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        widget.selectedTime.format(context),
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 16,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 48,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                spacing: 12,
                children: [
                  for (var i = 0; i < _slotKeys.length; i++) _buildSlot(i),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }

  Widget _buildSlot(int index) {
    final time = TimeOfDay(hour: index ~/ 2, minute: (index % 2) * 30);
    return _TimeSlot(
      key: _slotKeys[index],
      label: time.format(context),
      isSelected: widget.selectedTime == time,
      onTap: _hasPassed(time) ? null : () => widget.onTimeSelected(time),
    );
  }
}

/// One time in the row; greyed out when [onTap] is null.
class _TimeSlot extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback? onTap;
  const _TimeSlot({super.key, required this.label, required this.isSelected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final onSurface = theme.colorScheme.onSurface;
    final enabled = onTap != null;
    final selected = isSelected && enabled;

    return Semantics(
      button: true,
      enabled: enabled,
      selected: selected,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected
                ? theme.colorScheme.primary
                : onSurface.withValues(alpha: enabled ? 0.05 : 0.02),
            borderRadius: BorderRadius.circular(16),
            border: selected ? null : Border.all(color: onSurface.withValues(alpha: 0.05)),
          ),
          child: Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: selected ? Colors.white : onSurface.withValues(alpha: enabled ? 0.7 : 0.25),
              fontWeight: selected ? FontWeight.bold : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}
