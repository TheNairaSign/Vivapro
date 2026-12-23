import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vivapro/pages/splash_screen.dart';

void main() {
  Widget app(Widget? child, {bool reduceMotion = false}) => MaterialApp(
        builder: (context, navigator) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
          child: navigator!,
        ),
        home: SplashScreen(child: child),
      );

  testWidgets('shows the first screen after the animation', (tester) async {
    await tester.pumpWidget(app(const Text('home')));
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.bySemanticsLabel('Reach'), findsOneWidget);
    expect(find.text('home'), findsNothing);

    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Reach'), findsNothing);
    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('waits until the first screen is known', (tester) async {
    await tester.pumpWidget(app(null));
    await tester.pump(const Duration(seconds: 5));
    await tester.pump(const Duration(seconds: 1));
    expect(find.bySemanticsLabel('Reach'), findsOneWidget);

    await tester.pumpWidget(app(const Text('home')));
    await tester.pumpAndSettle();
    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('swaps screens without replaying, as when onboarding finishes', (tester) async {
    await tester.pumpWidget(app(const Text('onboarding')));
    await tester.pumpAndSettle();
    await tester.pumpWidget(app(const Center(child: Text('home'))));
    await tester.pump();
    expect(find.text('home'), findsOneWidget);
    expect(find.text('onboarding'), findsNothing);
    expect(find.bySemanticsLabel('Reach'), findsNothing);
  });

  testWidgets('shortens the splash with reduced motion', (tester) async {
    await tester.pumpWidget(app(const Text('home'), reduceMotion: true));
    await tester.pump(const Duration(milliseconds: 501));
    await tester.pumpAndSettle();
    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('status bar icons turn dark again on the light first screen', (tester) async {
    await tester.pumpWidget(app(const Scaffold(body: Text('home'))));
    await tester.pump();
    expect(SystemChrome.latestStyle?.statusBarIconBrightness, Brightness.light);
    await tester.pumpAndSettle();
    expect(SystemChrome.latestStyle?.statusBarIconBrightness, Brightness.dark);
  });

  testWidgets('can be removed mid-animation', (tester) async {
    await tester.pumpWidget(app(const Text('home')));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpWidget(const SizedBox());
    expect(tester.takeException(), isNull);
  });
}
