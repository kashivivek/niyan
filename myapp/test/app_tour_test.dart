import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:myapp/models/user_model.dart';
import 'package:myapp/widgets/app_tour.dart';

Future<void> _open(WidgetTester tester) async {
  await tester.pumpWidget(MaterialApp(
    home: Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: ElevatedButton(onPressed: () => showAppTour(context), child: const Text('open')),
        ),
      ),
    ),
  ));
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  test('accounts without the flag count as having seen the tour', () {
    expect(UserModel(uid: 'a').tourCompleted, isTrue);
    expect(UserModel(uid: 'a', tourCompleted: false).copyWith(name: 'x').tourCompleted, isFalse);
  });

  testWidgets('walks through all four steps in order, then finishes', (tester) async {
    await _open(tester);
    for (var i = 0; i < appTourSteps.length; i++) {
      expect(find.text(appTourSteps[i].title), findsOneWidget);
      if (i < appTourSteps.length - 1) {
        expect(find.text('Next'), findsOneWidget);
        await tester.tap(find.byKey(const Key('tour_next')));
        await tester.pumpAndSettle();
      }
    }
    expect(find.text('Get started'), findsOneWidget);
    await tester.tap(find.byKey(const Key('tour_next')));
    await tester.pumpAndSettle();
    expect(find.text('Quick guide'), findsNothing);
  });

  testWidgets('back goes to the previous step', (tester) async {
    await _open(tester);
    expect(find.byKey(const Key('tour_back')), findsNothing);
    await tester.tap(find.byKey(const Key('tour_next')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tour_back')));
    await tester.pumpAndSettle();
    expect(find.text(appTourSteps[0].title), findsOneWidget);
  });

  testWidgets('skip closes the tour from any step', (tester) async {
    await _open(tester);
    await tester.tap(find.byKey(const Key('tour_next')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tour_skip')));
    await tester.pumpAndSettle();
    expect(find.text('Quick guide'), findsNothing);
  });

  testWidgets('fits a narrow phone and a wide desktop window', (tester) async {
    for (final size in const [Size(320, 640), Size(1400, 900)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await _open(tester);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const Key('tour_skip')));
      await tester.pumpAndSettle();
    }
  });
}
