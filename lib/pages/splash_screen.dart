import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vivapro/widgets/reach_wordmark.dart';
import 'package:vivapro/widgets/reach_mark.dart';

/// Plays the opening animation, then fades to [child].
///
/// [child] is null while the first screen is still being decided; the splash
/// stays up until it is known. Later changes to [child] (finishing onboarding)
/// swap straight in without replaying the splash.
class SplashScreen extends StatefulWidget {
  final Widget? child;
  const SplashScreen({super.key, required this.child});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2000),
  );
  bool _started = false;
  bool _finished = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    // With reduced motion, show the finished logo briefly instead of drawing it.
    final Future<void> played;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
      played = Future.delayed(const Duration(milliseconds: 500));
    } else {
      played = _controller.forward().orCancel;
    }
    played.then(
      (_) {
        if (mounted) setState(() => _finished = true);
      },
      onError: (_) {}, // canceled: disposed mid-animation
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final child = widget.child;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 350),
      child: _finished && child != null
          // Restores readable status bar icons: the splash's white ones would
          // otherwise stick on screens that don't set their own style.
          ? AnnotatedRegion<SystemUiOverlayStyle>(
              key: const ValueKey('app'),
              value: Theme.of(context).brightness == Brightness.dark
                  ? SystemUiOverlayStyle.light
                  : SystemUiOverlayStyle.dark,
              child: child,
            )
          : _SplashContent(key: const ValueKey('splash'), animation: _controller),
    );
  }
}

class _SplashContent extends StatelessWidget {
  final Animation<double> animation;
  const _SplashContent({super.key, required this.animation});

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: ReachBrand.violet,
        body: Center(child: ReachWordmark(animation: animation)),
      ),
    );
  }
}
