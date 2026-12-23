import 'package:flutter/material.dart';

/// Full-width filled button used at the bottom of sheets.
class AppPrimaryButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final double height;
  final VoidCallback onPressed;
  const AppPrimaryButton({
    super.key,
    required this.label,
    this.icon,
    this.height = 52,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FilledButton.icon(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        minimumSize: Size.fromHeight(height),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        foregroundColor: Colors.white,
        textStyle: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.bold),
      ),
      icon: icon == null ? null : Icon(icon, size: 18),
      label: Text(label),
    );
  }
}

/// Full-width button with the app's thin violet outline.
class AppOutlinedButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final double height;
  final VoidCallback onPressed;
  const AppOutlinedButton({
    super.key,
    required this.label,
    this.icon,
    this.height = 52,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return OutlinedButton.icon(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        minimumSize: Size.fromHeight(height),
        side: BorderSide(color: theme.colorScheme.primary.withValues(alpha: 0.3)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.bold),
      ),
      icon: icon == null ? null : Icon(icon, size: 18),
      label: Text(label),
    );
  }
}

/// Selectable chip matching the call-frequency chips.
class AppChoiceChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const AppChoiceChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          decoration: BoxDecoration(
            color: selected ? colors.primary : colors.primary.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: selected ? colors.onPrimary : colors.onSurface.withValues(alpha: 0.6),
              fontWeight: selected ? FontWeight.bold : FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

/// Icon on a pale rounded square of the same colour.
class AppIconTile extends StatelessWidget {
  final IconData icon;

  /// Defaults to the primary colour.
  final Color? color;
  const AppIconTile(this.icon, {super.key, this.color});

  @override
  Widget build(BuildContext context) {
    final color = this.color ?? Theme.of(context).colorScheme.primary;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, size: 22, color: color),
    );
  }
}

/// Title with a tinted icon tile, as on the favorite form's cards.
class AppSectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  const AppSectionHeader({super.key, required this.icon, required this.title});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      spacing: 16,
      children: [
        AppIconTile(icon),
        Expanded(
          child: Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
        ),
      ],
    );
  }
}
