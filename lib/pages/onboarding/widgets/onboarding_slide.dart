import 'package:flutter/material.dart';

/// One onboarding page: an illustration that takes whatever room is left above
/// a headline and a sentence.
class OnboardingSlide extends StatelessWidget {
  final String title;
  final String description;
  final Widget illustration;

  const OnboardingSlide({
    super.key,
    required this.title,
    required this.description,
    required this.illustration,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: LayoutBuilder(
        builder: (context, constraints) => Column(
          children: [
            Expanded(
              child: Center(
                // Decorative: the text below says the same thing.
                child: ExcludeSemantics(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: MediaQuery.withNoTextScaling(child: illustration),
                  ),
                ),
              ),
            ),
            // Only scrolls when large text runs out of room on a small phone.
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: constraints.maxHeight * 0.7),
              child: SingleChildScrollView(
                child: _SlideText(title: title, description: description),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SlideText extends StatelessWidget {
  final String title;
  final String description;
  const _SlideText({required this.title, required this.description});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        const SizedBox(height: 16),
        Text(
          title,
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          description,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
            height: 1.45,
          ),
        ),
      ],
    );
  }
}
