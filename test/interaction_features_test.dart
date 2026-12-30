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

final _indicator = find.byKey(CapsuleNavBar.indicatorKey);

Widget _host(Widget child, {TextDirection direction = TextDirection.ltr}) =>
    MaterialApp(
      home: Directionality(
        textDirection: direction,
        child: Scaffold(
          body: Align(alignment: Alignment.bottomCenter, child: child),
        ),
      ),
    );

/// Whether the text [label] is on screen and can be hit.
bool _reachable(String label) =>
    find.text(label).hitTestable().evaluate().isNotEmpty;

void main() {
  group('onDestinationLongPress', () {
    testWidgets('reports the index, in place of the tooltip', (tester) async {
      final pressed = <int>[];
      await tester.pumpWidget(
        _host(
          CapsuleNavBar(
            destinations: _items,
            activeIndex: 0,
            showLabels: false,
            onDestinationSelected: (_) {},
            onDestinationLongPress: pressed.add,
          ),
        ),
      );
      await tester.longPress(find.byIcon(Icons.person));
      await tester.pumpAndSettle();
      expect(pressed, [2]);
      expect(find.byType(Tooltip), findsNothing);
    });

    testWidgets('a destination with a menu keeps it', (tester) async {
      final pressed = <int>[];
      await tester.pumpWidget(
        _host(
          CapsuleNavBar(
            destinations: [
              NavBarDestination(
                label: 'A',
                lineIcon: Icons.home,
                menuItems: [
                  NavBarMenuItem(
                    label: 'Pin',
                    icon: Icons.push_pin,
                    onSelected: () {},
                  ),
                ],
              ),
            ],
            activeIndex: 0,
            onDestinationSelected: (_) {},
            onDestinationLongPress: pressed.add,
          ),
        ),
      );
      await tester.longPress(find.text('A'));
      await tester.pumpAndSettle();
      expect(pressed, isEmpty);
      expect(find.text('Pin'), findsOneWidget);
      expect(find.byIcon(Icons.push_pin), findsOneWidget);
    });
  });

  group('canSelect', () {
    testWidgets('refuses a tap, leaving the highlight', (tester) async {
      final selected = <int>[];
      await tester.pumpWidget(
        _host(
          CapsuleNavBar(
            destinations: _items,
            activeIndex: 0,
            canSelect: (i) => i != 2,
            onDestinationSelected: selected.add,
          ),
        ),
      );
      final start = tester.getRect(_indicator);
      await tester.tap(find.text('C'));
      await tester.pumpAndSettle();
      expect(selected, isEmpty);
      expect(tester.getRect(_indicator), start);
      await tester.tap(find.text('B'));
      expect(selected, [1]);
    });

    testWidgets('snaps the pill back after a refused drag', (tester) async {
      final selected = <int>[];
      await tester.pumpWidget(
        _host(
          CapsuleNavBar(
            destinations: _items,
            activeIndex: 0,
            dragToSelect: true,
            canSelect: (i) => i != 2,
            onDestinationSelected: selected.add,
          ),
        ),
      );
      final start = tester.getRect(_indicator);
      await tester.timedDrag(
        find.text('A'),
        tester.getCenter(find.text('C')) - tester.getCenter(find.text('A')),
        const Duration(milliseconds: 200),
      );
      await tester.pumpAndSettle();
      expect(selected, isEmpty);
      expect(tester.getRect(_indicator), start);
    });
  });

  group('hiding', () {
    CapsuleNavBar bar({bool visible = true, bool keyboard = false}) =>
        CapsuleNavBar(
          destinations: _items,
          activeIndex: 0,
          visible: visible,
          hideWhenKeyboardVisible: keyboard,
          onDestinationSelected: (_) {},
        );

    testWidgets('visible: false slides the bar out of reach', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_host(bar()));
      expect(_reachable('A'), isTrue);
      await tester.pumpWidget(_host(bar(visible: false)));
      await tester.pumpAndSettle();
      expect(_reachable('A'), isFalse);
      expect(find.semantics.byLabel('A'), findsNothing);
      await tester.pumpWidget(_host(bar()));
      await tester.pumpAndSettle();
      expect(_reachable('A'), isTrue);
      expect(find.semantics.byLabel('A'), findsOne);
      handle.dispose();
    });

    testWidgets('hides under the keyboard, inside a Scaffold', (tester) async {
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_host(bar(keyboard: true)));
      tester.view.viewInsets = const FakeViewPadding(bottom: 600);
      await tester.pumpAndSettle();
      expect(_reachable('A'), isFalse);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      expect(_reachable('A'), isTrue);
    });

    testWidgets('a rail leaves towards the start', (tester) async {
      await tester.pumpWidget(
        _host(
          CapsuleNavBar(
            destinations: _items,
            activeIndex: 0,
            axis: Axis.vertical,
            visible: false,
            onDestinationSelected: (_) {},
          ),
          direction: TextDirection.rtl,
        ),
      );
      final slide = tester.widget<AnimatedSlide>(find.byType(AnimatedSlide));
      expect(slide.offset, const Offset(1, 0));
    });
  });

  group('layout', () {
    testWidgets('expandWidth fills what it is given', (tester) async {
      await tester.pumpWidget(
        _host(
          CapsuleNavBar(
            destinations: _items,
            activeIndex: 0,
            expandWidth: true,
            onDestinationSelected: (_) {},
          ),
        ),
      );
      final first = tester.getCenter(find.text('A')).dx;
      final last = tester.getCenter(find.text('D')).dx;
      // 800 wide, less 16 margin and 4 padding each side, in four slots.
      expect(last - first, moreOrLessEquals(760 / 4 * 3));
    });

    testWidgets('alignment moves the capsule, directionally', (tester) async {
      for (final direction in TextDirection.values) {
        await tester.pumpWidget(
          _host(
            CapsuleNavBar(
              destinations: _items,
              activeIndex: 0,
              alignment: AlignmentDirectional.centerEnd,
              onDestinationSelected: (_) {},
            ),
            direction: direction,
          ),
        );
        final xs = [
          tester.getCenter(find.text('A')).dx,
          tester.getCenter(find.text('D')).dx,
        ];
        expect(
          (xs[0] + xs[1]) / 2,
          direction == TextDirection.ltr ? greaterThan(500) : lessThan(300),
        );
      }
    });

    testWidgets('leading and trailing sit beside the capsule', (tester) async {
      tester.view.physicalSize = const Size(360, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _host(
          CapsuleNavBar(
            destinations: _items,
            activeIndex: 0,
            leading: const SizedBox.square(key: Key('lead'), dimension: 48),
            trailing: const SizedBox.square(key: Key('trail'), dimension: 48),
            onDestinationSelected: (_) {},
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      final lead = tester.getRect(find.byKey(const Key('lead')));
      final trail = tester.getRect(find.byKey(const Key('trail')));
      expect(lead.right, lessThan(tester.getRect(find.text('A')).left));
      expect(trail.left, greaterThan(tester.getRect(find.text('D')).right));
      expect(lead.left, 16);
      expect(trail.right, 344);
    });

    testWidgets('accessories stack around a rail', (tester) async {
      await tester.pumpWidget(
        _host(
          CapsuleNavBar(
            destinations: _items,
            activeIndex: 0,
            axis: Axis.vertical,
            leading: const SizedBox.square(key: Key('lead'), dimension: 40),
            onDestinationSelected: (_) {},
          ),
        ),
      );
      expect(
        tester.getRect(find.byKey(const Key('lead'))).bottom,
        lessThan(tester.getRect(find.text('A')).top),
      );
    });
  });

  group('builders', () {
    testWidgets('indicatorBuilder draws the indicator', (tester) async {
      await tester.pumpWidget(
        _host(
          CapsuleNavBar(
            destinations: _items,
            activeIndex: 1,
            indicatorBuilder: (_, i) => Placeholder(key: Key('ind$i')),
            onDestinationSelected: (_) {},
          ),
        ),
      );
      expect(
        find.descendant(
          of: _indicator,
          matching: find.byKey(const Key('ind1')),
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('D'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('ind3')), findsOneWidget);
    });

    testWidgets('labelBuilder draws the labels', (tester) async {
      await tester.pumpWidget(
        _host(
          CapsuleNavBar(
            destinations: _items,
            activeIndex: 0,
            labelBuilder: (_, d, selected, style) =>
                Text('${d.label}:$selected', style: style),
            onDestinationSelected: (_) {},
          ),
        ),
      );
      expect(find.text('A:true'), findsOneWidget);
      expect(find.text('B:false'), findsOneWidget);
      await tester.tap(find.text('B:false'));
      await tester.pumpAndSettle();
      expect(find.text('B:true'), findsOneWidget);
    });
  });

  testWidgets('reselecting scrolls the page to its start', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    final selected = <int>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            controller: controller,
            children: const [SizedBox(height: 3000)],
          ),
          bottomNavigationBar: CapsuleNavBar(
            destinations: _items,
            activeIndex: 0,
            reselectScrollController: (i) => i == 0 ? controller : null,
            onDestinationSelected: selected.add,
          ),
        ),
      ),
    );
    controller.jumpTo(500);
    await tester.tap(find.text('B'));
    await tester.pumpAndSettle();
    expect(controller.offset, 500);
    await tester.tap(find.text('A'));
    await tester.pumpAndSettle();
    expect(controller.offset, 500);
    await tester.tap(find.text('A'));
    await tester.pumpAndSettle();
    expect(controller.offset, 0);
    expect(selected, [1, 0, 0]);
  });

  group('badges', () {
    const inbox = NavBarDestination(
      label: 'Inbox',
      lineIcon: Icons.mail,
      showBadge: true,
      badgeColor: Color(0xFF00FF00),
      badgeSemanticLabel: 'New mail',
    );

    testWidgets('own colour and announcement', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        _host(
          CapsuleNavBar(
            destinations: const [inbox],
            activeIndex: 0,
            onDestinationSelected: (_) {},
          ),
        ),
      );
      expect(
        tester.widget<Badge>(find.byType(Badge)).backgroundColor,
        const Color(0xFF00FF00),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('Inbox')).value,
        'New mail',
      );
      handle.dispose();
    });

    testWidgets('hideBadgeWhenSelected', (tester) async {
      await tester.pumpWidget(
        _host(
          CapsuleNavBar(
            destinations: [inbox, _items[1]],
            activeIndex: 0,
            hideBadgeWhenSelected: true,
            onDestinationSelected: (_) {},
          ),
        ),
      );
      expect(find.byType(Badge), findsNothing);
      await tester.tap(find.text('B'));
      await tester.pumpAndSettle();
      expect(find.byType(Badge), findsOneWidget);
    });

    test('copyWith replaces and clears', () {
      final counted = inbox.copyWith(badgeCount: 3);
      expect(counted.badgeCount, 3);
      expect(counted.badgeColor, inbox.badgeColor);
      expect(counted, isNot(inbox));
      expect(counted.copyWith(clearBadgeCount: true), inbox);
      expect(
        inbox.copyWith(clearBadgeColor: true, clearBadgeSemanticLabel: true),
        const NavBarDestination(
          label: 'Inbox',
          lineIcon: Icons.mail,
          showBadge: true,
        ),
      );
    });
  });

  group('fixes', () {
    testWidgets('keys with an out-of-range index and overflow', (tester) async {
      Widget build(List<NavBarDestination> items, int active) => _host(
        CapsuleNavBar(
          destinations: items,
          activeIndex: active,
          maxVisibleDestinations: 3,
          arrowKeyNavigation: true,
          onDestinationSelected: (_) {},
        ),
      );
      await tester.pumpWidget(build(_items, 9));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('arrows with a modifier are left alone', (tester) async {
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
      for (final modifier in [
        LogicalKeyboardKey.altLeft,
        LogicalKeyboardKey.metaLeft,
        LogicalKeyboardKey.controlLeft,
      ]) {
        await tester.sendKeyDownEvent(modifier);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.sendKeyUpEvent(modifier);
      }
      expect(selected, isEmpty);
    });

    testWidgets("moreDestination's count and enabled are kept", (tester) async {
      await tester.pumpWidget(
        _host(
          CapsuleNavBar(
            destinations: _items,
            activeIndex: 0,
            maxVisibleDestinations: 3,
            moreDestination: const NavBarDestination(
              label: 'More',
              lineIcon: Icons.more_horiz,
              badgeCount: 7,
              enabled: false,
            ),
            onDestinationSelected: (_) {},
          ),
        ),
      );
      expect(find.text('7'), findsOneWidget);
      await tester.tap(find.text('More'));
      await tester.pumpAndSettle();
      expect(find.text('D'), findsNothing);
    });

    testWidgets('a squeezed rail keeps the indicator on its slot', (
      tester,
    ) async {
      final selected = <int>[];
      await tester.pumpWidget(
        _host(
          SizedBox(
            height: 180,
            child: CapsuleNavBar(
              destinations: _items,
              activeIndex: 3,
              axis: Axis.vertical,
              showLabels: false,
              dragToSelect: true,
              onDestinationSelected: selected.add,
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(
        tester.getCenter(_indicator).dy,
        moreOrLessEquals(tester.getCenter(find.byIcon(Icons.mail)).dy),
      );
      await tester.timedDrag(
        find.byIcon(Icons.mail),
        tester.getCenter(find.byIcon(Icons.person)) -
            tester.getCenter(find.byIcon(Icons.mail)),
        const Duration(milliseconds: 200),
      );
      await tester.pumpAndSettle();
      expect(selected, [2]);
    });

    testWidgets('a slide from an out-of-range start counts from 0', (
      tester,
    ) async {
      Widget build(int active) => _host(
        CapsuleNavBar(
          destinations: _items,
          activeIndex: active,
          distanceScaledDuration: true,
          onDestinationSelected: (_) {},
        ),
      );
      await tester.pumpWidget(build(-1));
      await tester.pumpWidget(build(2));
      expect(
        tester.widget<AnimatedAlign>(find.byType(AnimatedAlign)).duration,
        kCapsuleNavBarDuration * 2,
      );
    });

    testWidgets('the overflow tile is not rebuilt by a selection change', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(
          CapsuleNavBar(
            destinations: _items,
            activeIndex: 0,
            maxVisibleDestinations: 3,
            onDestinationSelected: (_) {},
          ),
        ),
      );
      final built = <int>[];
      CapsuleNavBar.debugOnTileBuild = built.add;
      addTearDown(() => CapsuleNavBar.debugOnTileBuild = null);
      await tester.tap(find.text('B'));
      await tester.pump();
      expect(built.toSet(), {0, 1});
    });

    testWidgets('hiding on scroll rebuilds no tile', (tester) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ListView(
              controller: controller,
              children: const [SizedBox(height: 3000)],
            ),
            bottomNavigationBar: CapsuleNavBar(
              destinations: _items,
              activeIndex: 0,
              hideOnScrollController: controller,
              iconBuilder: (_, _, _, _, size) =>
                  SizedBox.square(dimension: size),
              onDestinationSelected: (_) {},
            ),
          ),
        ),
      );
      final built = <int>[];
      CapsuleNavBar.debugOnTileBuild = built.add;
      addTearDown(() => CapsuleNavBar.debugOnTileBuild = null);
      await tester.drag(find.byType(ListView), const Offset(0, -300));
      await tester.pumpAndSettle();
      expect(_reachable('A'), isFalse);
      expect(built, isEmpty);
    });
  });

  group('review fixes', () {
    CapsuleNavBar plain({
      int active = 0,
      Widget? trailing,
      bool dragToSelect = false,
      bool Function(int)? canSelect,
      ValueChanged<int>? onLongPress,
      List<NavBarDestination> items = _items,
    }) => CapsuleNavBar(
      destinations: items,
      activeIndex: active,
      trailing: trailing,
      dragToSelect: dragToSelect,
      canSelect: canSelect,
      onDestinationLongPress: onLongPress,
      onDestinationSelected: (_) {},
    );

    testWidgets('a long press gives feedback once', (tester) async {
      var vibrations = 0;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'HapticFeedback.vibrate') vibrations++;
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await tester.pumpWidget(_host(plain(onLongPress: (_) {})));
      await tester.longPress(find.text('B'));
      expect(vibrations, 1);
    });

    testWidgets('a disabled destination keeps its tooltip', (tester) async {
      await tester.pumpWidget(
        _host(
          plain(
            onLongPress: (_) {},
            items: const [
              NavBarDestination(
                label: 'Off',
                lineIcon: Icons.lock,
                tooltip: 'Sign in first',
                enabled: false,
              ),
            ],
          ),
        ),
      );
      await tester.longPress(find.text('Off'));
      await tester.pumpAndSettle();
      expect(find.text('Sign in first'), findsOneWidget);
    });

    testWidgets('a refused drag restores an out-of-range highlight', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(plain(active: -1, dragToSelect: true, canSelect: (i) => i != 2)),
      );
      final start = tester.getRect(_indicator);
      await tester.timedDrag(
        find.text('A'),
        tester.getCenter(find.text('C')) - tester.getCenter(find.text('A')),
        const Duration(milliseconds: 200),
      );
      await tester.pumpAndSettle();
      expect(tester.getRect(_indicator), start);
    });

    testWidgets('adding an accessory keeps the capsule state', (tester) async {
      await tester.pumpWidget(_host(plain()));
      final before = tester.state(find.byType(AnimatedAlign));
      await tester.pumpWidget(
        _host(plain(trailing: const SizedBox.square(dimension: 40))),
      );
      expect(tester.state(find.byType(AnimatedAlign)), same(before));
      await tester.pumpWidget(_host(plain()));
      expect(tester.state(find.byType(AnimatedAlign)), same(before));
    });

    testWidgets('the overflow keeps the dot for unseen destinations', (
      tester,
    ) async {
      Widget build(int active) => _host(
        CapsuleNavBar(
          destinations: [
            ..._items.take(2),
            _items[2].copyWith(showBadge: true),
            _items[3].copyWith(showBadge: true),
          ],
          activeIndex: active,
          maxVisibleDestinations: 3,
          hideBadgeWhenSelected: true,
          onDestinationSelected: (_) {},
        ),
      );
      await tester.pumpWidget(build(2));
      expect(find.byType(Badge), findsOneWidget);
      // The only badged hidden destination is the one being viewed.
      await tester.pumpWidget(
        _host(
          CapsuleNavBar(
            destinations: [..._items.take(3), _items[3]]
              ..[2] = _items[2].copyWith(showBadge: true),
            activeIndex: 2,
            maxVisibleDestinations: 3,
            hideBadgeWhenSelected: true,
            onDestinationSelected: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(Badge), findsNothing);
    });

    test('copyWith of an icon carries a defaulted fill icon along', () {
      final changed = _items[0].copyWith(lineIcon: Icons.star);
      expect(changed.fillIcon, Icons.star);
      const filled = NavBarDestination(
        label: 'F',
        lineIcon: Icons.home_outlined,
        fillIcon: Icons.home,
      );
      expect(filled.copyWith(lineIcon: Icons.star).fillIcon, Icons.home);
    });

    testWidgets('canSelect covers keys and the overflow menu', (tester) async {
      final asked = <int>[];
      final selected = <int>[];
      await tester.pumpWidget(
        _host(
          CapsuleNavBar(
            destinations: _items,
            activeIndex: 0,
            maxVisibleDestinations: 3,
            arrowKeyNavigation: true,
            canSelect: (i) {
              asked.add(i);
              return false;
            },
            onDestinationSelected: selected.add,
          ),
        ),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.tap(find.text('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('D'));
      await tester.pumpAndSettle();
      expect(asked, [1, 3]);
      expect(selected, isEmpty);
    });
  });
}
