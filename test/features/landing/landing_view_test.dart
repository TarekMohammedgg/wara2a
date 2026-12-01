import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:wara2a/features/landing/views/landing_view.dart';

void main() {
  Future<List<int>> pumpOnboarding(WidgetTester tester) async {
    final finished = <int>[];
    final router = GoRouter(
      initialLocation: '/welcome',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) =>
              const Scaffold(body: Center(child: Text('dashboard'))),
        ),
        GoRoute(
          path: '/welcome',
          builder: (context, state) =>
              LandingView(onFinished: () => finished.add(1)),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pump();
    return finished;
  }

  testWidgets('walks through the pages, then opens the dashboard', (
    tester,
  ) async {
    final finished = await pumpOnboarding(tester);

    expect(find.text('كل فواتيرك في مكان واحد'), findsOneWidget);
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.text('التالي'));
      await tester.pumpAndSettle();
    }
    expect(find.text('اعثر على أي فاتورة بسرعة'), findsOneWidget);

    await tester.tap(find.text('ابدأ الآن'));
    await tester.pumpAndSettle();

    expect(find.text('dashboard'), findsOneWidget);
    expect(finished, [1]);
  });

  testWidgets('skip finishes onboarding immediately', (tester) async {
    final finished = await pumpOnboarding(tester);

    await tester.tap(find.text('تخطي'));
    await tester.pumpAndSettle();

    expect(find.text('dashboard'), findsOneWidget);
    expect(finished, [1]);
  });
}
