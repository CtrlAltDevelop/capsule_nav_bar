import 'package:capsule_nav_bar/capsule_nav_bar.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _items = [
  NavBarDestination(label: 'A', lineIcon: Icons.home),
  NavBarDestination(label: 'B', lineIcon: Icons.search),
  NavBarDestination(label: 'C', lineIcon: Icons.person),
  NavBarDestination(label: 'D', lineIcon: Icons.mail),
];

const _theme = CapsuleNavBarTheme(
  barColor: Colors.white,
  indicatorColor: Colors.grey,
  selectedItemColor: Colors.black,
  unselectedItemColor: Colors.blueGrey,
);

final _indicator = find.byKey(CapsuleNavBar.indicatorKey);

Widget _host(Widget child, {CapsuleNavBarTheme theme = _theme}) => MaterialApp(
  theme: ThemeData(extensions: [theme]),
  home: Scaffold(
    body: Align(alignment: Alignment.bottomCenter, child: child),
  ),
);

Decoration _indicatorDecoration(WidgetTester tester) => tester
    .widget<DecoratedBox>(
      find.descendant(of: _indicator, matching: find.byType(DecoratedBox)),
    )
    .decoration;

void main() {
  CapsuleNavBar bar({
    List<NavBarDestination> items = _items,
    int activeIndex = 0,
    ValueChanged<int>? onSelected,
    NavBarIndicatorStyle? style,
  }) => CapsuleNavBar(
    destinations: items,
    activeIndex: activeIndex,
    onDestinationSelected: onSelected ?? (_) {},
    indicatorStyle: style,
  );

  group('theme', () {
    testWidgets('colours and styles the badges', (tester) async {
      await tester.pumpWidget(
        _host(
          bar(
            items: const [
              NavBarDestination(
                label: 'A',
                lineIcon: Icons.home,
                badgeCount: 2,
              ),
            ],
          ),
          theme: _theme.copyWith(
            badgeColor: Colors.green,
            badgeTextColor: Colors.yellow,
            badgeTextStyle: const TextStyle(fontSize: 9),
          ),
        ),
      );
      final badge = tester.widget<Badge>(find.byType(Badge));
      expect(badge.backgroundColor, Colors.green);
      expect(badge.textColor, Colors.yellow);
      expect(badge.textStyle!.fontSize, 9);
    });

    testWidgets('fills the indicator with a gradient and shadows', (
      tester,
    ) async {
      const gradient = LinearGradient(colors: [Colors.red, Colors.blue]);
      const shadows = [BoxShadow(blurRadius: 2)];
      await tester.pumpWidget(
        _host(
          bar(),
          theme: _theme.copyWith(
            indicatorGradient: gradient,
            indicatorShadows: shadows,
          ),
        ),
      );
      final decoration = _indicatorDecoration(tester) as ShapeDecoration;
      expect(decoration.gradient, gradient);
      expect(decoration.shadows, shadows);
    });

    test('compares, copies and lerps the new fields', () {
      final other = _theme.copyWith(
        indicatorStyle: NavBarIndicatorStyle.dot,
        indicatorShadows: const [BoxShadow(blurRadius: 2)],
        badgeColor: Colors.green,
      );
      expect(other, isNot(_theme));
      expect(_theme.lerp(other, 1).indicatorStyle, NavBarIndicatorStyle.dot);
      expect(_theme.lerp(other, 1).indicatorShadows, other.indicatorShadows);
      expect(other.copyWith(clearBadgeColor: true).badgeColor, isNull);
    });

    for (final style in [
      NavBarIndicatorStyle.underline,
      NavBarIndicatorStyle.dot,
    ]) {
      testWidgets('draws a small $style at the bottom', (tester) async {
        await tester.pumpWidget(_host(bar(style: style)));
        final slot = tester.getRect(_indicator);
        final mark = tester.getRect(
          find.descendant(of: _indicator, matching: find.byType(DecoratedBox)),
        );
        expect(mark.width, lessThan(slot.width / 2));
        expect(mark.height, lessThan(6));
        expect(mark.bottom, slot.bottom);
      });
    }
  });

  testWidgets('accentColor colours the selected destination and underline', (
    tester,
  ) async {
    const items = [
      NavBarDestination(
        label: 'A',
        lineIcon: Icons.home,
        accentColor: Colors.red,
      ),
      NavBarDestination(label: 'B', lineIcon: Icons.search),
    ];
    await tester.pumpWidget(
      _host(bar(items: items, style: NavBarIndicatorStyle.underline)),
    );
    expect(tester.widget<Icon>(find.byIcon(Icons.home)).color, Colors.red);
    expect(tester.widget<Text>(find.text('A')).style!.color, Colors.red);
    expect((_indicatorDecoration(tester) as ShapeDecoration).color, Colors.red);
    await tester.tap(find.text('B'));
    await tester.pumpAndSettle();
    expect(tester.widget<Icon>(find.byIcon(Icons.home)).color, Colors.blueGrey);
    expect(
      (_indicatorDecoration(tester) as ShapeDecoration).color,
      Colors.grey,
    );
  });

  for (final axis in Axis.values) {
    for (final uneven in [false, true]) {
      testWidgets('centerAction docks in the middle ($axis uneven $uneven)', (
        tester,
      ) async {
        var pressed = 0;
        final selected = <int>[];
        await tester.pumpWidget(
          _host(
            CapsuleNavBar(
              destinations: _items,
              activeIndex: 0,
              axis: axis,
              activeLabelOnly: uneven,
              onDestinationSelected: selected.add,
              centerAction: IconButton(
                onPressed: () => pressed++,
                icon: const Icon(Icons.add),
              ),
            ),
          ),
        );
        double along(Finder f) => axis == Axis.horizontal
            ? tester.getCenter(f).dx
            : tester.getCenter(f).dy;
        final add = along(find.byIcon(Icons.add));
        expect(add, greaterThan(along(find.byIcon(Icons.search))));
        expect(add, lessThan(along(find.byIcon(Icons.person))));
        await tester.tap(find.byIcon(Icons.add));
        await tester.tap(find.byIcon(Icons.person));
        await tester.pumpAndSettle();
        expect(pressed, 1);
        expect(selected, [2]);
        expect(
          along(_indicator),
          closeTo(along(find.widgetWithIcon(InkWell, Icons.person)), 1),
        );
      });
    }
  }

  testWidgets('maxVisibleDestinations folds the rest into More', (
    tester,
  ) async {
    final selected = <int>[];
    await tester.pumpWidget(
      _host(
        CapsuleNavBar(
          destinations: _items,
          activeIndex: 0,
          maxVisibleDestinations: 3,
          onDestinationSelected: selected.add,
        ),
      ),
    );
    expect(find.text('C'), findsNothing);
    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    expect(selected, isEmpty);
    await tester.tap(find.text('D'));
    await tester.pumpAndSettle();
    expect(selected, [3]);
    expect(
      tester.getCenter(_indicator).dx,
      closeTo(tester.getCenter(find.text('More')).dx, 1),
    );
  });

  for (final uneven in [false, true]) {
    for (final axis in Axis.values) {
      testWidgets('dragToSelect slides and reports once ($axis $uneven)', (
        tester,
      ) async {
        final selected = <int>[];
        await tester.pumpWidget(
          _host(
            CapsuleNavBar(
              destinations: _items,
              activeIndex: 0,
              axis: axis,
              activeLabelOnly: uneven,
              dragToSelect: true,
              onDestinationSelected: selected.add,
            ),
          ),
        );
        Offset at(IconData icon) =>
            tester.getCenter(find.widgetWithIcon(InkWell, icon));
        final gesture = await tester.startGesture(at(Icons.home));
        final end = at(Icons.person);
        final start = at(Icons.home);
        for (var i = 1; i <= 10; i++) {
          await gesture.moveTo(Offset.lerp(start, end, i / 10)!);
          await tester.pump();
        }
        expect(selected, isEmpty);
        await gesture.up();
        await tester.pumpAndSettle();
        expect(selected, hasLength(1));
        expect(selected.single, greaterThan(0));
      });
    }
  }

  testWidgets('arrow keys select the neighbour, wrapping', (tester) async {
    final selected = <int>[];
    await tester.pumpWidget(
      _host(
        CapsuleNavBar(
          destinations: _items,
          activeIndex: 0,
          arrowKeyNavigation: true,
          onDestinationSelected: selected.add,
        ),
      ),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.sendKeyEvent(LogicalKeyboardKey.home);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.end);
    await tester.pumpAndSettle();
    expect(selected, [1, 2, 0, 3, 3]);
  });

  testWidgets('hideOnScrollController hides and reveals the bar', (
    tester,
  ) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Stack(
            children: [
              ListView(
                controller: controller,
                children: const [SizedBox(height: 3000)],
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: CapsuleNavBar(
                  destinations: _items,
                  activeIndex: 0,
                  hideOnScrollController: controller,
                  onDestinationSelected: (_) {},
                ),
              ),
            ],
          ),
        ),
      ),
    );
    final shown = tester.getTopLeft(_indicator).dy;
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(_indicator).dy, greaterThan(shown));
    await tester.drag(find.byType(ListView), const Offset(0, 100));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(_indicator).dy, shown);
  });

  testWidgets('animateBadges scales the badge in and between counts', (
    tester,
  ) async {
    Widget badged(int count) => _host(
      CapsuleNavBar(
        destinations: [
          NavBarDestination(
            label: 'A',
            lineIcon: Icons.home,
            badgeCount: count,
          ),
        ],
        activeIndex: 0,
        animateBadges: true,
        onDestinationSelected: (_) {},
      ),
    );
    await tester.pumpWidget(badged(0));
    expect(find.byType(Badge), findsNothing);
    await tester.pumpWidget(badged(1));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pumpAndSettle();
    await tester.pumpWidget(badged(2));
    await tester.pump(const Duration(milliseconds: 100));
    // The old count leaves while the new one arrives.
    expect(find.text('1'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('1'), findsNothing);
  });
}
