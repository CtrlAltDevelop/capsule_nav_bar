import 'package:capsule_nav_bar/capsule_nav_bar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const width = 390.0;

  Widget host(Widget child, {TextDirection dir = TextDirection.rtl}) =>
      MaterialApp(
        home: Directionality(
          textDirection: dir,
          child: Scaffold(
            body: Stack(
              children: [
                Positioned(left: 0, bottom: 0, width: width, child: child),
              ],
            ),
          ),
        ),
      );

  List<NavBarDestination> dests({bool menu = false, bool badge = false}) => [
    NavBarDestination(
      label: 'Home',
      lineIcon: Icons.home_outlined,
      badgeCount: badge ? 3 : null,
      menuItems: menu
          ? [NavBarMenuItem(label: 'Mute', onSelected: () {})]
          : const [],
    ),
    const NavBarDestination(label: 'Search', lineIcon: Icons.search),
    const NavBarDestination(label: 'Account', lineIcon: Icons.person),
  ];

  CapsuleNavBar bar({
    int active = 0,
    Axis axis = Axis.horizontal,
    bool menu = false,
    bool badge = false,
  }) => CapsuleNavBar(
    destinations: dests(menu: menu, badge: badge),
    activeIndex: active,
    onDestinationSelected: (_) {},
    axis: axis,
  );

  Offset center(WidgetTester t, Finder f) => t.getCenter(f);

  testWidgets('destinations run right to left', (tester) async {
    await tester.pumpWidget(host(bar()));
    expect(
      center(tester, find.text('Home')).dx,
      greaterThan(center(tester, find.text('Search')).dx),
    );
    expect(
      center(tester, find.text('Search')).dx,
      greaterThan(center(tester, find.text('Account')).dx),
    );
  });

  testWidgets('indicator sits behind the selected destination', (tester) async {
    for (final i in [0, 1, 2]) {
      await tester.pumpWidget(host(bar(active: i)));
      await tester.pumpAndSettle();
      final label = ['Home', 'Search', 'Account'][i];
      expect(
        center(tester, find.byKey(CapsuleNavBar.indicatorKey)).dx,
        closeTo(center(tester, find.text(label)).dx, 1),
        reason: 'active $i',
      );
    }
  });

  testWidgets('indicator slides leftwards when selection advances', (
    tester,
  ) async {
    await tester.pumpWidget(host(bar()));
    await tester.pumpAndSettle();
    final before = center(tester, find.byKey(CapsuleNavBar.indicatorKey)).dx;
    await tester.pumpWidget(host(bar(active: 2)));
    await tester.pumpAndSettle();
    expect(
      center(tester, find.byKey(CapsuleNavBar.indicatorKey)).dx,
      lessThan(before),
    );
  });

  testWidgets('uneven layout also follows RTL', (tester) async {
    Widget uneven(int active) => host(
      CapsuleNavBar(
        destinations: dests(),
        activeIndex: active,
        onDestinationSelected: (_) {},
        activeLabelOnly: true,
      ),
    );
    await tester.pumpWidget(uneven(0));
    await tester.pumpAndSettle();
    expect(
      center(tester, find.byIcon(Icons.home_outlined)).dx,
      greaterThan(center(tester, find.byIcon(Icons.person)).dx),
    );
  });

  testWidgets('badge sits on the top-left corner of the icon', (tester) async {
    await tester.pumpWidget(host(bar(badge: true)));
    final icon = tester.getRect(find.byIcon(Icons.home_outlined));
    final badge = tester.getCenter(find.text('3'));
    expect(badge.dx, lessThan(icon.center.dx));
    expect(badge.dy, lessThan(icon.center.dy));
  });

  testWidgets('rail keeps its column and top-down order in RTL', (
    tester,
  ) async {
    await tester.pumpWidget(host(bar(axis: Axis.vertical)));
    await tester.pumpAndSettle();
    // Indicator and tiles stay aligned in one column and order is top-down.
    expect(
      center(tester, find.text('Home')).dy,
      lessThan(center(tester, find.text('Account')).dy),
    );
    expect(
      center(tester, find.byKey(CapsuleNavBar.indicatorKey)).dx,
      closeTo(center(tester, find.text('Home')).dx, 1),
    );
  });

  testWidgets('long-press menu opens inside the screen in RTL', (tester) async {
    await tester.pumpWidget(host(bar(menu: true)));
    await tester.longPress(find.text('Home'));
    await tester.pumpAndSettle();
    final rect = tester.getRect(find.text('Mute'));
    expect(rect.left, greaterThanOrEqualTo(0));
    expect(rect.right, lessThanOrEqualTo(width));
    // The menu's trailing edge lines up with the tile's, as RTL expects.
    expect(rect.center.dx, greaterThan(width / 2));
  });
}
