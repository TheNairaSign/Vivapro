import 'dart:math' as math;

import 'package:flutter/material.dart';

const _width = 320.0;

/// Fades and lifts [child] in, [order] steps after the slide appears.
class _Reveal extends StatelessWidget {
  final int order;
  final Widget child;
  const _Reveal({required this.order, required this.child});

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final delay = order * 120;
    final total = delay + 450;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      curve: Interval(delay / total, 1, curve: Curves.easeOutCubic),
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, 20 * (1 - t)), child: child),
      ),
      child: child,
    );
  }
}

class _Avatar extends StatelessWidget {
  final String name;
  final double size;
  const _Avatar(this.name, {required this.size});

  @override
  Widget build(BuildContext context) {
    return ClipOval(
      child: Image.asset(
        'assets/avatars/$name.jpg',
        width: size,
        height: size,
        // The files are 2800px square; decode them near display size.
        cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round(),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: _width,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
      ),
      child: child,
    );
  }
}

class _Person extends StatelessWidget {
  final String avatar;
  final String name;
  final String detail;
  final Widget? trailing;
  const _Person({required this.avatar, required this.name, required this.detail, this.trailing});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        _Avatar(avatar, size: 48),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              Text(
                detail,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                ),
              ),
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}

/// Favorites gathered around one large avatar on a ring.
class PeopleIllustration extends StatelessWidget {
  const PeopleIllustration({super.key});

  static const _around = ['girl', 'afro-kid', 'braid-girl', 'flat-top-boy'];
  static const _radius = 120.0;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return SizedBox.square(
      dimension: _width,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: _radius * 2,
            height: _radius * 2,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: primary.withValues(alpha: 0.08),
              border: Border.all(color: primary.withValues(alpha: 0.35), width: 3),
            ),
          ),
          const _Reveal(order: 0, child: _Avatar('brown-hair-girl', size: 112)),
          for (final (i, name) in _around.indexed)
            Transform.translate(
              offset: Offset.fromDirection(-math.pi / 4 + i * math.pi / 2, _radius),
              child: _Reveal(order: i + 1, child: _Avatar(name, size: 72)),
            ),
        ],
      ),
    );
  }
}

/// Check-up days for one person, and the reminder they lead to.
class CheckupIllustration extends StatelessWidget {
  const CheckupIllustration({super.key});

  static const _days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  static const _selected = {3, 6};

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Reveal(
          order: 0,
          child: _Card(
            child: Column(
              children: [
                const _Person(avatar: 'braid-girl', name: 'Ada', detail: 'Thursdays and Sundays'),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (final (i, day) in _days.indexed)
                      _DayDot(label: day, selected: _selected.contains(i)),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        _Reveal(
          order: 3,
          child: _Card(
            child: Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: theme.colorScheme.primary,
                  child: const Icon(Icons.notifications_rounded, color: Colors.white),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Check-up day',
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      Text('Time to check in with Ada', style: theme.textTheme.bodyMedium),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _DayDot extends StatelessWidget {
  final String label;
  final bool selected;
  const _DayDot({required this.label, required this.selected});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    return Container(
      width: 36,
      height: 36,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? primary : primary.withValues(alpha: 0.08),
      ),
      child: Text(
        label,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: selected ? Colors.white : theme.colorScheme.onSurface.withValues(alpha: 0.65),
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// People ordered by who is due, as on the home screen.
class AttentionIllustration extends StatelessWidget {
  const AttentionIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget call(Color background, Color icon) => CircleAvatar(
      radius: 20,
      backgroundColor: background,
      child: Icon(Icons.call_rounded, size: 20, color: icon),
    );
    final quiet = call(scheme.primary.withValues(alpha: 0.1), scheme.primary);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Reveal(
          order: 0,
          child: _Card(
            child: _Person(
              avatar: 'girl',
              name: 'Zainab',
              detail: 'Due today',
              trailing: call(scheme.primary, Colors.white),
            ),
          ),
        ),
        const SizedBox(height: 12),
        _Reveal(
          order: 1,
          child: _Card(
            child: _Person(avatar: 'flat-top-boy', name: 'Tobi', detail: 'Due tomorrow', trailing: quiet),
          ),
        ),
        const SizedBox(height: 12),
        _Reveal(
          order: 2,
          child: _Card(
            child: _Person(
              avatar: 'braid-girl',
              name: 'Ada',
              detail: 'On track',
              trailing: Icon(Icons.check_circle_rounded, size: 40, color: scheme.primary.withValues(alpha: 0.35)),
            ),
          ),
        ),
      ],
    );
  }
}
