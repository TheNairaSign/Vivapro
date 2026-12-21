import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vivapro/pages/onboarding/onboarding_page.dart';
import 'package:vivapro/widgets/loop_lockup.dart';
import 'package:vivapro/widgets/loop_mark.dart';

/// First-run welcome. Opens looking exactly like the end of the splash, then
/// the logo moves up as the message and button unfold beneath it.
class StartPage extends StatefulWidget {
  const StartPage({super.key});

  @override
  State<StartPage> createState() => _StartPageState();
}

class _StartPageState extends State<StartPage> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  );
  // Starts late so the splash has finished fading out first.
  late final _unfold = _controller.drive(
    CurveTween(curve: const Interval(0.35, 1, curve: Curves.easeInOutCubic)),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    MediaQuery.disableAnimationsOf(context) ? _controller.value = 1 : _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: LoopBrand.violet,
        body: LayoutBuilder(
          builder: (context, constraints) => Column(
            children: [
              const Expanded(
                child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: LoopLockup())),
              ),
              // Only scrolls when large text runs out of room on a small phone.
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: constraints.maxHeight * 0.7),
                child: SingleChildScrollView(
                  child: SizeTransition(
                    sizeFactor: _unfold,
                    child: FadeTransition(opacity: _unfold, child: const _WelcomeMessage()),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WelcomeMessage extends StatelessWidget {
  const _WelcomeMessage();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(28, 0, 28, 28),
      child: Column(
        children: [
          Text(
            'Stay close to the people who matter',
            textAlign: TextAlign.center,
            style: textTheme.headlineMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 32),
          FilledButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const OnboardingPage()),
            ),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: LoopBrand.violet,
              minimumSize: const Size.fromHeight(56),
              textStyle: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            child: const Text('See how it works'),
          ),
        ],
      ),
    );
  }
}
