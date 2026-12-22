import 'package:capsule_nav_bar/capsule_nav_bar.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _items = [
  NavBarDestination(label: 'A', lineIcon: Icons.home),
  NavBarDestination(label: 'B', lineIcon: Icons.search),
  NavBarDestination(label: 'C', lineIcon: Icons.person),
];

Widget _host(Widget child, {double width = 390}) => MaterialApp(
  home: Scaffold(
    body: Align(
      alignment: Alignment.bottomLeft,
      child: SizedBox(width: width, child: child),
    ),
  ),
);

void main() {
  testWidgets('a replaced onSelectedDoubleTap is the one called', (
    tester,
  ) async {
    final calls = <String>[];
    Widget bar(String name) => _host(
      CapsuleNavBar(
        destinations: _items,
        activeIndex: 0,
        onDestinationSelected: (_) {},
        onSelectedDoubleTap: (_) => calls.add(name),
      ),
    );
    await tester.pumpWidget(bar('old'));
    await tester.pumpWidget(bar('new'));
    await tester.tap(find.text('A'));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.text('A'));
    await tester.pumpAndSettle();
    expect(calls, ['new']);
  });

  testWidgets('a stable iconBuilder reading outside state is not stale', (
    tester,
  ) async {
    var version = 1;
    Widget icon(
      BuildContext _,
      NavBarDestination d,
      bool s,
      Color c,
      double size,
    ) => Text('${d.label}$version');
    Widget bar() => _host(
      CapsuleNavBar(
        destinations: _items,
        activeIndex: 0,
        iconBuilder: icon,
        onDestinationSelected: (_) {},
      ),
    );
    await tester.pumpWidget(bar());
    version = 2;
    await tester.pumpWidget(bar());
    expect(find.text('C2'), findsOneWidget);
  });

  testWidgets('screen readers can open the long-press menu', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _host(
        CapsuleNavBar(
          destinations: [
            NavBarDestination(
              label: 'A',
              lineIcon: Icons.home,
              menuItems: [NavBarMenuItem(label: 'Clear', onSelected: () {})],
            ),
          ],
          activeIndex: 0,
          onDestinationSelected: (_) {},
        ),
      ),
    );
    final node = tester.getSemantics(find.bySemanticsLabel('A'));
    expect(node, isSemantics(hasLongPressAction: true));
    node.owner!.performAction(node.id, SemanticsAction.longPress);
    await tester.pumpAndSettle();
    expect(find.text('Clear'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('shrinking destinations highlights a valid activeIndex', (
    tester,
  ) async {
    Widget bar(List<NavBarDestination> items) => _host(
      CapsuleNavBar(
        destinations: items,
        activeIndex: 1,
        onDestinationSelected: (_) {},
      ),
    );
    await tester.pumpWidget(bar(_items));
    await tester.tap(find.text('C'));
    await tester.pumpAndSettle();
    await tester.pumpWidget(bar(_items.sublist(0, 2)));
    await tester.pumpAndSettle();
    expect(
      tester.getCenter(find.byKey(CapsuleNavBar.indicatorKey)).dx,
      closeTo(tester.getCenter(find.text('B')).dx, 1),
    );
  });

  for (final uneven in [false, true]) {
    testWidgets('itemSpacing wider than the bar is dropped (uneven $uneven)', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(
          CapsuleNavBar(
            destinations: _items,
            activeIndex: 0,
            itemSpacing: 200,
            activeLabelOnly: uneven,
            onDestinationSelected: (_) {},
          ),
          width: 200,
        ),
      );
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(InkWell).last).width, greaterThan(20));
    });
  }
}
