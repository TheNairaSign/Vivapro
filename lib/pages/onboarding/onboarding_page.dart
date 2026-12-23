import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vivapro/core/providers/onboarding_provider.dart';
import 'package:vivapro/pages/onboarding/widgets/onboarding_illustrations.dart';
import 'package:vivapro/pages/onboarding/widgets/onboarding_slide.dart';

class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({super.key});

  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage> {
  static const _slides = [
    OnboardingSlide(
      title: 'Choose your people',
      description: 'Add the family and friends you never want to lose touch with.',
      illustration: PeopleIllustration(),
    ),
    OnboardingSlide(
      title: 'Pick your days',
      description: 'Decide when to check in with each person. Reach reminds you that morning.',
      illustration: CheckupIllustration(),
    ),
    OnboardingSlide(
      title: 'See who needs a call',
      description: 'Your contacts stay on your phone, unless you turn on Google Drive backup.',
      illustration: AttentionIllustration(),
    ),
  ];

  final _pageController = PageController();
  int _page = 0;
  bool _finishing = false;

  bool get _isLast => _page == _slides.length - 1;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _next() {
    if (_isLast) {
      _finish();
    } else if (MediaQuery.disableAnimationsOf(context)) {
      _pageController.jumpToPage(_page + 1);
    } else {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  Future<void> _finish() async {
    if (_finishing) return;
    _finishing = true;
    // Swaps the screen underneath to home before this one is popped off it.
    await ref.read(onboardingProvider.notifier).completeOnboarding();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: SafeArea(
          minimum: const EdgeInsets.only(bottom: 28),
          child: Column(
            children: [
              _SkipButton(visible: !_isLast, onPressed: _finish),
              Expanded(
                child: PageView(
                  controller: _pageController,
                  onPageChanged: (page) => setState(() => _page = page),
                  children: _slides,
                ),
              ),
              const SizedBox(height: 24),
              _PageDots(count: _slides.length, current: _page),
              const SizedBox(height: 24),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: FilledButton(
                  onPressed: _next,
                  style: FilledButton.styleFrom(
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(56),
                    textStyle: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  child: Text(_isLast ? 'Get started' : 'Next'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SkipButton extends StatelessWidget {
  final bool visible;
  final VoidCallback onPressed;
  const _SkipButton({required this.visible, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: Padding(
        padding: const EdgeInsets.only(right: 12),
        // Keeps its space on the last page so the slides don't shift.
        child: Visibility.maintain(
          visible: visible,
          child: TextButton(onPressed: visible ? onPressed : null, child: const Text('Skip')),
        ),
      ),
    );
  }
}

class _PageDots extends StatelessWidget {
  final int count;
  final int current;
  const _PageDots({required this.count, required this.current});

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Semantics(
      label: 'Page ${current + 1} of $count',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < count; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              margin: const EdgeInsets.symmetric(horizontal: 4),
              height: 8,
              width: i == current ? 24 : 8,
              decoration: BoxDecoration(
                color: i == current ? primary : primary.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
        ],
      ),
    );
  }
}
