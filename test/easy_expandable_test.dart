import 'package:easy_expandable/easy_expandable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const Key _bodyKey = Key('body');

Widget _host({
  bool initiallyExpanded = false,
  bool? isExpanded,
  ValueChanged<bool>? onExpansionChanged,
  bool maintainState = false,
}) {
  return MaterialApp(
    home: Scaffold(
      body: Expandable(
        initiallyExpanded: initiallyExpanded,
        isExpanded: isExpanded,
        onExpansionChanged: onExpansionChanged,
        maintainState: maintainState,
        header: (BuildContext context, bool expanded) =>
            Text(expanded ? 'open' : 'closed'),
        child: const SizedBox(key: _bodyKey, height: 100, width: 100),
      ),
    ),
  );
}

void main() {
  testWidgets('collapsed by default and does not build the body', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_host());

    expect(find.text('closed'), findsOneWidget);
    expect(find.byKey(_bodyKey), findsNothing);
  });

  testWidgets('respects initiallyExpanded', (WidgetTester tester) async {
    await tester.pumpWidget(_host(initiallyExpanded: true));

    expect(find.text('open'), findsOneWidget);
    expect(find.byKey(_bodyKey), findsOneWidget);
  });

  testWidgets('uncontrolled: tapping the header toggles the body', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_host());

    await tester.tap(find.text('closed'));
    await tester.pumpAndSettle();
    expect(find.text('open'), findsOneWidget);
    expect(find.byKey(_bodyKey), findsOneWidget);

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('closed'), findsOneWidget);
    expect(find.byKey(_bodyKey), findsNothing);
  });

  testWidgets('reports the requested state via onExpansionChanged', (
    WidgetTester tester,
  ) async {
    final List<bool> changes = <bool>[];
    await tester.pumpWidget(_host(onExpansionChanged: changes.add));

    await tester.tap(find.text('closed'));
    await tester.pumpAndSettle();

    expect(changes, <bool>[true]);
  });

  testWidgets('controlled: ignores taps until the parent updates isExpanded', (
    WidgetTester tester,
  ) async {
    final List<bool> changes = <bool>[];
    await tester.pumpWidget(
      _host(isExpanded: false, onExpansionChanged: changes.add),
    );

    await tester.tap(find.text('closed'));
    await tester.pumpAndSettle();

    // The parent kept isExpanded == false, so the body must stay hidden even
    // though the tap was reported.
    expect(changes, <bool>[true]);
    expect(find.text('closed'), findsOneWidget);
    expect(find.byKey(_bodyKey), findsNothing);
  });

  testWidgets('controlled: animates when the parent flips isExpanded', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_host(isExpanded: false));
    expect(find.byKey(_bodyKey), findsNothing);

    await tester.pumpWidget(_host(isExpanded: true));
    await tester.pumpAndSettle();
    expect(find.byKey(_bodyKey), findsOneWidget);
  });

  testWidgets('switching controlled -> uncontrolled keeps the current state', (
    WidgetTester tester,
  ) async {
    // Open, in controlled mode.
    await tester.pumpWidget(_host(isExpanded: true));
    await tester.pumpAndSettle();
    expect(find.text('open'), findsOneWidget);
    expect(find.byKey(_bodyKey), findsOneWidget);

    // Drop to uncontrolled (initiallyExpanded defaults to false).
    await tester.pumpWidget(_host());
    await tester.pumpAndSettle();

    // Must stay open rather than snapping back to the stale collapsed default,
    // and the header must agree with the body.
    expect(find.text('open'), findsOneWidget);
    expect(find.byKey(_bodyKey), findsOneWidget);

    // A single tap should collapse it — no wasted first tap.
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('closed'), findsOneWidget);
    expect(find.byKey(_bodyKey), findsNothing);
  });

  testWidgets('maintainState keeps the collapsed body in the tree', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_host(maintainState: true));

    expect(find.byKey(_bodyKey), findsOneWidget);
  });

  group('ExpandableController', () {
    testWidgets('opens and closes the widget programmatically', (
      WidgetTester tester,
    ) async {
      final ExpandableController controller = ExpandableController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Expandable(
              controller: controller,
              header: (BuildContext context, bool expanded) =>
                  Text(expanded ? 'open' : 'closed'),
              child: const SizedBox(key: _bodyKey, height: 100, width: 100),
            ),
          ),
        ),
      );

      expect(find.byKey(_bodyKey), findsNothing);

      controller.expand();
      await tester.pumpAndSettle();
      expect(find.text('open'), findsOneWidget);
      expect(find.byKey(_bodyKey), findsOneWidget);

      controller.toggle();
      await tester.pumpAndSettle();
      expect(find.text('closed'), findsOneWidget);
      expect(find.byKey(_bodyKey), findsNothing);
    });

    testWidgets('a header tap flows through the controller', (
      WidgetTester tester,
    ) async {
      final ExpandableController controller = ExpandableController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Expandable(
              controller: controller,
              header: (BuildContext context, bool expanded) =>
                  Text(expanded ? 'open' : 'closed'),
              child: const SizedBox(key: _bodyKey, height: 100, width: 100),
            ),
          ),
        ),
      );

      await tester.tap(find.text('closed'));
      await tester.pumpAndSettle();

      expect(controller.isExpanded, isTrue);
      expect(find.byKey(_bodyKey), findsOneWidget);
    });
  });

  group('ExpandableHeader', () {
    Widget headerHost(ExpandableHeader header) =>
        MaterialApp(home: Scaffold(body: header));

    testWidgets('renders the title and a chevron by default', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        headerHost(
          const ExpandableHeader(title: Text('Section'), isExpanded: false),
        ),
      );

      expect(find.text('Section'), findsOneWidget);
      expect(find.byIcon(Icons.expand_more), findsOneWidget);
    });

    testWidgets('rotates the chevron with the expanded state', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        headerHost(
          const ExpandableHeader(title: Text('Section'), isExpanded: false),
        ),
      );
      expect(
        tester.widget<AnimatedRotation>(find.byType(AnimatedRotation)).turns,
        0.0,
      );

      await tester.pumpWidget(
        headerHost(
          const ExpandableHeader(title: Text('Section'), isExpanded: true),
        ),
      );
      expect(
        tester.widget<AnimatedRotation>(find.byType(AnimatedRotation)).turns,
        0.5,
      );
    });

    testWidgets('a custom trailing replaces the chevron', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        headerHost(
          const ExpandableHeader(
            title: Text('Section'),
            isExpanded: false,
            trailing: Icon(Icons.star),
          ),
        ),
      );

      expect(find.byIcon(Icons.star), findsOneWidget);
      expect(find.byIcon(Icons.expand_more), findsNothing);
    });

    testWidgets('showIcon: false hides the chevron', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        headerHost(
          const ExpandableHeader(
            title: Text('Section'),
            isExpanded: false,
            showIcon: false,
          ),
        ),
      );

      expect(find.byIcon(Icons.expand_more), findsNothing);
    });
  });

  group('ExpandableGroup', () {
    Widget groupHost({
      ExpandableGroupController? controller,
      bool allowMultiple = false,
      List<int> initial = const <int>[],
    }) {
      return MaterialApp(
        home: Scaffold(
          body: ExpandableGroup(
            controller: controller,
            allowMultiple: allowMultiple,
            initialExpandedIndexes: initial,
            children: <ExpandableGroupChild>[
              for (int i = 0; i < 3; i++)
                ExpandableGroupChild(
                  header: (BuildContext context, bool expanded) => Text('h$i'),
                  body: SizedBox(key: Key('b$i'), height: 40, width: 40),
                ),
            ],
          ),
        ),
      );
    }

    testWidgets('accordion: opening one collapses the others', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(groupHost(initial: <int>[0]));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('b0')), findsOneWidget);

      await tester.tap(find.text('h1'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('b1')), findsOneWidget);
      expect(find.byKey(const Key('b0')), findsNothing);
    });

    testWidgets('allowMultiple keeps several open', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(groupHost(allowMultiple: true));
      await tester.pumpAndSettle();

      await tester.tap(find.text('h0'));
      await tester.tap(find.text('h2'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('b0')), findsOneWidget);
      expect(find.byKey(const Key('b2')), findsOneWidget);
      expect(find.byKey(const Key('b1')), findsNothing);
    });

    testWidgets('expandAll opens every entry when multiple are allowed', (
      WidgetTester tester,
    ) async {
      final ExpandableGroupController controller = ExpandableGroupController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        groupHost(controller: controller, allowMultiple: true),
      );
      await tester.pumpAndSettle();

      controller.expandAll();
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('b0')), findsOneWidget);
      expect(find.byKey(const Key('b1')), findsOneWidget);
      expect(find.byKey(const Key('b2')), findsOneWidget);
    });

    testWidgets('expandAll is a no-op in accordion mode', (
      WidgetTester tester,
    ) async {
      final ExpandableGroupController controller = ExpandableGroupController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(groupHost(controller: controller));
      await tester.pumpAndSettle();

      controller.expandAll();
      await tester.pumpAndSettle();

      // Single-open group: nothing should open.
      expect(find.byKey(const Key('b0')), findsNothing);
      expect(find.byKey(const Key('b1')), findsNothing);
      expect(find.byKey(const Key('b2')), findsNothing);
    });

    testWidgets('collapseAll closes everything via the controller', (
      WidgetTester tester,
    ) async {
      final ExpandableGroupController controller =
          ExpandableGroupController(initialExpanded: <int>[1]);
      addTearDown(controller.dispose);

      await tester.pumpWidget(groupHost(controller: controller));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('b1')), findsOneWidget);

      controller.collapseAll();
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('b0')), findsNothing);
      expect(find.byKey(const Key('b1')), findsNothing);
      expect(find.byKey(const Key('b2')), findsNothing);
    });
  });
}
