import 'package:capsule_nav_bar/capsule_nav_bar.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Widget host(Widget child, {TextDirection dir = TextDirection.ltr}) =>
      MaterialApp(
        home: Directionality(
          textDirection: dir,
          child: Scaffold(
            body: Stack(
              children: [
                Positioned(left: 0, bottom: 0, width: 390, child: child),
              ],
            ),
          ),
        ),
      );

  List<NavBarDestination> dests({
    int? count,
    int max = 99,
    List<NavBarMenuItem> menu = const [],
  }) => [
    NavBarDestination(
      label: 'Home',
      lineIcon: Icons.home_outlined,
      badgeCount: count,
      badgeMaxCount: max,
      menuItems: menu,
    ),
    const NavBarDestination(label: 'Search', lineIcon: Icons.search),
    const NavBarDestination(label: 'Account', lineIcon: Icons.person),
  ];

  Widget bar({
    required List<NavBarDestination> destinations,
    int active = 0,
    ValueChanged<int>? onSelected,
    Axis axis = Axis.horizontal,
    bool scaled = false,
    bool haptics = false,
  }) => CapsuleNavBar(
    destinations: destinations,
    activeIndex: active,
    onDestinationSelected: onSelected ?? (_) {},
    axis: axis,
    distanceScaledDuration: scaled,
    hapticFeedback: haptics,
  );

  final indicator = find.byKey(CapsuleNavBar.indicatorKey);

  group('numeric badge', () {
    testWidgets('shows the count', (tester) async {
      await tester.pumpWidget(host(bar(destinations: dests(count: 7))));
      expect(find.text('7'), findsOneWidget);
    });

    testWidgets('caps at badgeMaxCount', (tester) async {
      await tester.pumpWidget(host(bar(destinations: dests(count: 120))));
      expect(find.text('99+'), findsOneWidget);
    });

    testWidgets('hides at zero', (tester) async {
      await tester.pumpWidget(host(bar(destinations: dests(count: 0))));
      expect(find.byType(Badge), findsNothing);
    });

    testWidgets('is read out by screen readers', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(host(bar(destinations: dests(count: 5))));
      expect(find.bySemanticsLabel('Home'), findsOneWidget);
      expect(tester.getSemantics(find.bySemanticsLabel('Home')).value, '5');
      handle.dispose();
    });
  });

  group('slide duration', () {
    testWidgets('scales with the distance travelled', (tester) async {
      Future<double> travelled(bool scaled) async {
        await tester.pumpWidget(
          host(bar(destinations: dests(), scaled: scaled)),
        );
        final start = tester.getCenter(indicator).dx;
        await tester.pumpWidget(
          host(bar(destinations: dests(), active: 2, scaled: scaled)),
        );
        await tester.pump(const Duration(milliseconds: 300));
        return tester.getCenter(indicator).dx - start;
      }

      final plain = await travelled(false);
      final slow = await travelled(true);
      expect(slow, lessThan(plain)); // 2 steps: twice as long, not there yet
    });
  });

  group('rail mode', () {
    testWidgets('stacks destinations vertically and slides the pill down', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(bar(destinations: dests(), axis: Axis.vertical)),
      );
      final home = tester.getCenter(find.text('Home'));
      final search = tester.getCenter(find.text('Search'));
      expect(search.dy, greaterThan(home.dy));
      expect(search.dx, closeTo(home.dx, 0.5));
      expect(
        tester.getCenter(indicator).dy,
        closeTo(tester.getCenter(find.byType(InkWell).at(0)).dy, 1),
      );

      await tester.pumpWidget(
        host(bar(destinations: dests(), axis: Axis.vertical, active: 2)),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getCenter(indicator).dy,
        closeTo(tester.getCenter(find.byType(InkWell).at(2)).dy, 1),
      );
    });

    testWidgets('taps report the index and work under RTL', (tester) async {
      int? tapped;
      await tester.pumpWidget(
        host(
          bar(
            destinations: dests(),
            axis: Axis.vertical,
            onSelected: (i) => tapped = i,
          ),
          dir: TextDirection.rtl,
        ),
      );
      await tester.tap(find.text('Account'));
      expect(tapped, 2);
    });
  });

  group('long-press menu', () {
    testWidgets('opens and reports the chosen item', (tester) async {
      String? chosen;
      await tester.pumpWidget(
        host(
          bar(
            destinations: dests(
              menu: [
                NavBarMenuItem(
                  label: 'Mark read',
                  onSelected: () => chosen = 'r',
                ),
                NavBarMenuItem(label: 'Mute', onSelected: () => chosen = 'm'),
              ],
            ),
          ),
        ),
      );
      await tester.longPress(find.text('Home'));
      await tester.pumpAndSettle();
      expect(find.text('Mark read'), findsOneWidget);
      await tester.tap(find.text('Mute'));
      await tester.pumpAndSettle();
      expect(chosen, 'm');
    });

    testWidgets('does nothing without items', (tester) async {
      await tester.pumpWidget(host(bar(destinations: dests())));
      await tester.longPress(find.text('Home'));
      await tester.pumpAndSettle();
      expect(find.byType(PopupMenuButton), findsNothing);
    });
  });

  group('haptic feedback', () {
    Future<List<String>> run(WidgetTester tester, bool on) async {
      final calls = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'HapticFeedback.vibrate') {
            calls.add(call.arguments as String);
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await tester.pumpWidget(host(bar(destinations: dests(), haptics: on)));
      await tester.tap(find.text('Search'));
      await tester.pump();
      return calls;
    }

    testWidgets('selection click when enabled', (tester) async {
      expect(
        await run(tester, true),
        contains('HapticFeedbackType.selectionClick'),
      );
    });

    testWidgets('silent by default', (tester) async {
      expect(
        await run(tester, false),
        isNot(contains('HapticFeedbackType.selectionClick')),
      );
    });
  });

  group('perf', () {
    testWidgets('only the changed tiles rebuild', (tester) async {
      final built = <int>[];
      CapsuleNavBar.debugOnTileBuild = built.add;
      addTearDown(() => CapsuleNavBar.debugOnTileBuild = null);
      await tester.pumpWidget(host(bar(destinations: dests())));
      built.clear();
      await tester.pumpWidget(host(bar(destinations: dests(), active: 1)));
      expect(built.toSet(), {0, 1}); // 2 untouched
      built.clear();
      await tester.pumpWidget(host(bar(destinations: dests(), active: 1)));
      expect(built, isEmpty);
    });
  });
}
