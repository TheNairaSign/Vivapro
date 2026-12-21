import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vivapro/core/providers/onboarding_provider.dart';
import 'package:vivapro/core/theme/app_theme.dart';
import 'package:vivapro/pages/onboarding/start_page.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Widget app({double textScale = 1, ThemeData? theme}) => ProviderScope(
        child: Consumer(
          builder: (context, ref, _) => MaterialApp(
            theme: theme ?? AppTheme.lightTheme,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
              child: child!,
            ),
            home: ref.watch(onboardingProvider) == true ? const Text('home') : const StartPage(),
          ),
        ),
      );

  Future<void> openSlides(WidgetTester tester) async {
    await tester.pumpAndSettle();
    await tester.tap(find.text('See how it works'));
    await tester.pumpAndSettle();
  }

  testWidgets('walks through every slide, then lands on home', (tester) async {
    await tester.pumpWidget(app());
    await openSlides(tester);
    expect(find.text('Choose your people'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Pick your days'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('See who needs a call'), findsOneWidget);

    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    expect(find.text('home'), findsOneWidget);
    expect((await SharedPreferences.getInstance()).getBool('has_completed_onboarding'), isTrue);
  });

  testWidgets('skip goes straight home', (tester) async {
    await tester.pumpWidget(app());
    await openSlides(tester);
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('fits a small phone with large text, in dark mode', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app(textScale: 1.5, theme: AppTheme.darkTheme));
    await openSlides(tester); // an overflow fails the test
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Get started'), findsOneWidget);
  });
}
