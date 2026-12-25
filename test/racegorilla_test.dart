// Tests for the changes this fork makes on top of upstream flutter_slidable.
// See "RaceGorilla changes" in the README.
import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:flutter_test/flutter_test.dart';

const _childKey = ValueKey('child');
const _width = 400.0;

Future<void> _pump(
  WidgetTester tester, {
  ActionPaneType preOpened = ActionPaneType.none,
  ValueChanged<ActionPaneType>? onChanged,
}) async {
  ActionPane pane(String label) => ActionPane(
        extentRatio: 0.25,
        motion: const ScrollMotion(),
        children: [SlidableAction(onPressed: (_) {}, label: label)],
      );
  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            textStyle: const TextStyle(fontSize: 31),
          ),
        ),
      ),
      home: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: _width,
          height: 80,
          child: Slidable(
            preOpenedActionPane: preOpened,
            onActionPaneChanged: onChanged,
            startActionPane: pane('start'),
            endActionPane: pane('end'),
            child: const SizedBox.expand(key: _childKey),
          ),
        ),
      ),
    ),
  );
}

double _childLeft(WidgetTester tester) =>
    tester.getTopLeft(find.byKey(_childKey)).dx;

void main() {
  group('preOpenedActionPane', () {
    testWidgets('is closed by default', (tester) async {
      await _pump(tester);
      expect(_childLeft(tester), 0);
      expect(find.byType(SlidableAction), findsNothing);
    });

    for (final (type, label, left) in [
      (ActionPaneType.start, 'start', 100.0),
      (ActionPaneType.end, 'end', -100.0),
    ]) {
      testWidgets('$label pane is open on the first frame', (tester) async {
        await _pump(tester, preOpened: type);
        expect(_childLeft(tester), left);
        expect(find.text(label), findsOneWidget);
      });

      testWidgets('dragging the $label pane continues from where it is open',
          (tester) async {
        await _pump(tester, preOpened: type);
        final towardClosed = Offset(-left.sign, 0);
        final gesture =
            await tester.startGesture(tester.getCenter(find.byKey(_childKey)));
        // The first move only wins the gesture arena; with
        // DragStartBehavior.down its distance counts as well.
        await gesture.moveBy(towardClosed * 30);
        await tester.pump();
        expect(_childLeft(tester), moreOrLessEquals(left * 0.7));
        await gesture.moveBy(towardClosed * 20);
        await tester.pump();
        expect(_childLeft(tester), moreOrLessEquals(left * 0.5));
        await gesture.up();
        await tester.pumpAndSettle();
      });

      testWidgets('closing the $label pane is reported once', (tester) async {
        final changes = <ActionPaneType>[];
        await _pump(tester, preOpened: type, onChanged: changes.add);
        expect(changes, isEmpty);

        await tester.drag(find.byKey(_childKey), Offset(-left, 0));
        await tester.pumpAndSettle();

        expect(_childLeft(tester), 0);
        expect(changes, [ActionPaneType.none]);
      });
    }

    testWidgets('opens when it is set on a rebuild', (tester) async {
      await _pump(tester);
      await _pump(tester, preOpened: ActionPaneType.start);
      await tester.pump();
      expect(_childLeft(tester), 100);
    });
  });

  testWidgets('actions follow a package:flutter/material.dart theme',
      (tester) async {
    await _pump(tester, preOpened: ActionPaneType.start);
    final text = tester.widget<RichText>(
      find.descendant(of: find.text('start'), matching: find.byType(RichText)),
    );
    expect(text.text.style!.fontSize, 31);
  });
}
