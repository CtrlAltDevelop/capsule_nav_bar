import 'dart:ui' show SemanticsRole;

import 'package:capsule_nav_bar/capsule_nav_bar.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Widget host(
    Widget child, {
    TextDirection direction = TextDirection.ltr,
    CapsuleNavBarTheme? theme,
    double width = 390,
  }) => MaterialApp(
    theme: ThemeData(extensions: theme == null ? const [] : [theme]),
    home: Directionality(
      textDirection: direction,
      child: Scaffold(
        body: Stack(
          children: [
            Positioned(left: 0, bottom: 0, width: width, child: child),
          ],
        ),
      ),
    ),
  );

  const destinations = [
    NavBarDestination(
      label: 'Home',
      lineIcon: Icons.home_outlined,
      fillIcon: Icons.home,
    ),
    NavBarDestination(
      label: 'Search',
      lineIcon: Icons.search_outlined,
      fillIcon: Icons.search,
    ),
    NavBarDestination(
      label: 'Account',
      lineIcon: Icons.person_outline,
      fillIcon: Icons.person,
    ),
  ];

  final indicator = find.byKey(CapsuleNavBar.indicatorKey);
  final scrim = find.byKey(CapsuleNavBar.scrimKey);

  /// The font size a label is drawn at — its style comes from the nearest
  /// [DefaultTextStyle] when the bar animates it.
  double fontOf(WidgetTester tester, String label) =>
      DefaultTextStyle.of(tester.element(find.text(label))).style.fontSize!;

  Rect rectOf(WidgetTester tester, Finder finder) =>
      tester.getRect(finder.first);

  group('CapsuleNavBar', () {
    testWidgets('active-label-only metrics are customizable', (tester) async {
      await tester.pumpWidget(
        host(
          CapsuleNavBar(
            destinations: destinations,
            activeIndex: 0,
            activeLabelOnly: true,
            activeItemFlex: 3,
            activeIconScale: 2,
            inactiveIconScale: 0.5,
            activeLabelScale: 2,
            onDestinationSelected: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      // 3 shares for the selected tile against 1 for each of the other two.
      expect(
        rectOf(tester, indicator).width,
        closeTo(3 * tester.getSize(find.byType(InkWell).last).width, 1),
      );
      double size(IconData i) => tester.widget<Icon>(find.byIcon(i)).size!;
      // Twice and half the default 20.
      expect(size(Icons.home), 40);
      expect(size(Icons.search_outlined), 10);
      expect(fontOf(tester, 'Home'), greaterThan(20));
    });

    for (final width in [null, 90.0]) {
      testWidgets('itemSpacing leaves a gap between items (activeItemWidth '
          '$width)', (tester) async {
        await tester.pumpWidget(
          host(
            CapsuleNavBar(
              destinations: destinations,
              activeIndex: 1,
              itemSpacing: 10,
              activeItemWidth: width,
              onDestinationSelected: (_) {},
            ),
          ),
        );
        await tester.pumpAndSettle();
        final tiles = [
          for (var i = 0; i < 3; i++)
            tester.getRect(find.byType(InkWell).at(i)),
        ];
        expect(tiles[1].left - tiles[0].right, closeTo(10, 0.5));
        expect(tiles[2].left - tiles[1].right, closeTo(10, 0.5));
        // The indicator sits exactly on the selected tile.
        expect(rectOf(tester, indicator).left, closeTo(tiles[1].left, 0.5));
        expect(rectOf(tester, indicator).width, closeTo(tiles[1].width, 0.5));
      });
    }

    testWidgets('iconLabelSpacing sets the icon-to-label gap per widget', (
      tester,
    ) async {
      Future<double> gap(double spacing) async {
        await tester.pumpWidget(
          host(
            CapsuleNavBar(
              destinations: destinations,
              activeIndex: 0,
              iconLabelSpacing: spacing,
              onDestinationSelected: (_) {},
            ),
          ),
        );
        await tester.pumpAndSettle();
        return tester.getTopLeft(find.text('Home')).dy -
            tester.getBottomLeft(find.byIcon(Icons.home)).dy;
      }

      expect(await gap(12) - await gap(2), closeTo(10, 0.5));
    });

    testWidgets('activeItemWidth widens the selected tab, keeping labels', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(
          CapsuleNavBar(
            destinations: destinations,
            activeIndex: 1,
            activeItemWidth: 90,
            onDestinationSelected: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(rectOf(tester, indicator).width, closeTo(90, 0.5));
      for (final d in destinations) {
        expect(find.text(d.label), findsOneWidget);
      }
      double size(IconData i) => tester.widget<Icon>(find.byIcon(i)).size!;
      expect(size(Icons.search), 24); // 20 * 1.2
      expect(size(Icons.home_outlined), 20);
      final fonts = [for (final d in destinations) fontOf(tester, d.label)];
      expect(fonts[1], greaterThan(fonts[0]));
    });

    testWidgets('activeLabelOnly shows only the active label, icon sizes', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(
          CapsuleNavBar(
            destinations: destinations,
            activeIndex: 1,
            activeLabelOnly: true,
            onDestinationSelected: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Search'), findsOneWidget);
      expect(find.text('Home'), findsNothing);
      expect(find.text('Account'), findsNothing);
      double size(IconData i) => tester.widget<Icon>(find.byIcon(i)).size!;
      expect(size(Icons.home_outlined), greaterThan(size(Icons.search)));
      // The selected tile is two shares wide, so a long label has room, and
      // its label is centred under the icon.
      expect(
        rectOf(tester, indicator).width,
        closeTo(2 * tester.getSize(find.byType(InkWell).first).width, 1),
      );
      expect(
        tester.getCenter(find.text('Search')).dx,
        closeTo(rectOf(tester, indicator).center.dx, 1),
      );
    });

    testWidgets('renders every label', (tester) async {
      await tester.pumpWidget(
        host(
          CapsuleNavBar(
            destinations: destinations,
            activeIndex: 0,
            onDestinationSelected: (_) {},
          ),
        ),
      );

      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Search'), findsOneWidget);
      expect(find.text('Account'), findsOneWidget);
    });

    testWidgets('draws the filled icon only for the active destination', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(
          CapsuleNavBar(
            destinations: destinations,
            activeIndex: 1,
            onDestinationSelected: (_) {},
          ),
        ),
      );

      expect(find.byIcon(Icons.search), findsOneWidget);
      expect(find.byIcon(Icons.search_outlined), findsNothing);
      expect(find.byIcon(Icons.home_outlined), findsOneWidget);
      expect(find.byIcon(Icons.home), findsNothing);
    });

    testWidgets('reports the tapped index', (tester) async {
      final taps = <int>[];
      await tester.pumpWidget(
        host(
          CapsuleNavBar(
            destinations: destinations,
            activeIndex: 0,
            onDestinationSelected: taps.add,
          ),
        ),
      );

      await tester.tap(find.text('Account'));
      expect(taps, [2]);
    });

    testWidgets('reports a tap on the already-active destination', (
      tester,
    ) async {
      final taps = <int>[];
      await tester.pumpWidget(
        host(
          CapsuleNavBar(
            destinations: destinations,
            activeIndex: 0,
            onDestinationSelected: taps.add,
          ),
        ),
      );

      await tester.tap(find.text('Home'));
      expect(taps, [0], reason: 'the host resets that branch to its root');
    });

    testWidgets('highlights a tap without waiting for the host', (
      tester,
    ) async {
      // activeIndex never moves, standing in for a host that is still
      // switching route — the bar must highlight the tap regardless.
      await tester.pumpWidget(
        host(
          CapsuleNavBar(
            destinations: destinations,
            activeIndex: 0,
            onDestinationSelected: (_) {},
          ),
        ),
      );

      await tester.tap(find.text('Search'));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.search), findsOneWidget);
      expect(find.byIcon(Icons.home_outlined), findsOneWidget);
    });

    testWidgets('ignores an out-of-range activeIndex', (tester) async {
      Widget bar(int index) => host(
        CapsuleNavBar(
          destinations: destinations,
          activeIndex: index,
          onDestinationSelected: (_) {},
        ),
      );

      await tester.pumpWidget(bar(2));
      await tester.pumpWidget(bar(-1));
      await tester.pumpAndSettle();

      expect(
        find.byIcon(Icons.person),
        findsOneWidget,
        reason: 'the highlight stays put while a router is between branches',
      );
    });

    testWidgets('sizes the indicator to one destination', (tester) async {
      await tester.pumpWidget(
        host(
          CapsuleNavBar(
            destinations: destinations,
            activeIndex: 0,
            onDestinationSelected: (_) {},
          ),
        ),
      );

      // 390 is wider than three destinations need, so each keeps the default
      // itemWidth and the indicator matches it.
      expect(rectOf(tester, indicator).width, closeTo(70, 0.01));
    });

    testWidgets('fills the width when its destinations need all of it', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(
          CapsuleNavBar(
            destinations: [...destinations, ...destinations.take(2)],
            activeIndex: 0,
            onDestinationSelected: (_) {},
          ),
        ),
      );

      // Five destinations at 70 plus 8 of bar padding is 358 — exactly 390
      // less the 16 margin either side.
      expect(rectOf(tester, indicator).width, closeTo(70, 0.01));
    });

    testWidgets('slides the indicator to the tapped destination', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(
          CapsuleNavBar(
            destinations: destinations,
            activeIndex: 0,
            onDestinationSelected: (_) {},
          ),
        ),
      );
      final start = rectOf(tester, indicator).left;

      await tester.tap(find.text('Account'));
      await tester.pumpAndSettle();

      expect(rectOf(tester, indicator).left, greaterThan(start));
    });

    testWidgets('slides the indicator leftwards under RTL', (tester) async {
      Widget bar(int index) => host(
        CapsuleNavBar(
          destinations: destinations,
          activeIndex: index,
          onDestinationSelected: (_) {},
        ),
        direction: TextDirection.rtl,
      );

      await tester.pumpWidget(bar(0));
      final first = rectOf(tester, indicator).left;

      await tester.pumpWidget(bar(2));
      await tester.pumpAndSettle();

      expect(rectOf(tester, indicator).left, lessThan(first));
    });

    testWidgets('shrinks the bar to the width it is given', (tester) async {
      await tester.pumpWidget(
        host(
          CapsuleNavBar(
            destinations: destinations,
            activeIndex: 0,
            onDestinationSelected: (_) {},
          ),
          width: 200,
        ),
      );

      // 200 - 32 margin - 8 padding, shared three ways.
      expect(rectOf(tester, indicator).width, closeTo(160 / 3, 0.01));
    });

    testWidgets('takes only the width its destinations need', (tester) async {
      await tester.pumpWidget(
        host(
          CapsuleNavBar(
            destinations: destinations,
            activeIndex: 0,
            onDestinationSelected: (_) {},
            itemWidth: 50,
          ),
          width: 600,
        ),
      );

      expect(rectOf(tester, indicator).width, closeTo(50, 0.01));
    });

    testWidgets('draws no scrim without a scrim colour', (tester) async {
      await tester.pumpWidget(
        host(
          CapsuleNavBar(
            destinations: destinations,
            activeIndex: 0,
            onDestinationSelected: (_) {},
          ),
          theme: const CapsuleNavBarTheme(
            barColor: Color(0xFFFFFFFF),
            indicatorColor: Color(0xFFEEEEEE),
            selectedItemColor: Color(0xFF000000),
            unselectedItemColor: Color(0xFF888888),
          ),
        ),
      );

      expect(scrim, findsNothing);
    });

    testWidgets('draws the scrim when the theme sets its colour', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(
          CapsuleNavBar(
            destinations: destinations,
            activeIndex: 0,
            onDestinationSelected: (_) {},
          ),
          theme: const CapsuleNavBarTheme(
            barColor: Color(0xFFFFFFFF),
            indicatorColor: Color(0xFFEEEEEE),
            selectedItemColor: Color(0xFF000000),
            unselectedItemColor: Color(0xFF888888),
            scrimColor: Color(0xFFFFFFFF),
          ),
        ),
      );

      expect(scrim, findsOneWidget);
    });

    testWidgets('drops the scrim for showScrim: false', (tester) async {
      await tester.pumpWidget(
        host(
          CapsuleNavBar(
            destinations: destinations,
            activeIndex: 0,
            onDestinationSelected: (_) {},
            showScrim: false,
            scrimColor: const Color(0xFFFFFFFF),
          ),
        ),
      );

      expect(scrim, findsNothing);
    });

    testWidgets('exposes destinations as buttons with their selected state', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        host(
          CapsuleNavBar(
            destinations: destinations,
            activeIndex: 1,
            onDestinationSelected: (_) {},
          ),
        ),
      );

      expect(
        tester.getSemantics(find.bySemanticsLabel('Search')),
        matchesSemantics(
          label: 'Search',
          isButton: true,
          isSelected: true,
          isFocusable: true,
          hasTapAction: true,
          hasSelectedState: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('prefers a destination semanticLabel over its label', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        host(
          CapsuleNavBar(
            destinations: const [
              NavBarDestination(
                label: 'Acct',
                lineIcon: Icons.person_outline,
                semanticLabel: 'Account',
              ),
            ],
            activeIndex: 0,
            onDestinationSelected: (_) {},
          ),
        ),
      );

      expect(find.bySemanticsLabel('Account'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('takes a gradient fill without the glass', (tester) async {
      const sheen = LinearGradient(
        colors: [Color(0xFF202020), Color(0xFF404040)],
      );
      await tester.pumpWidget(
        host(
          CapsuleNavBar(
            destinations: destinations,
            activeIndex: 0,
            onDestinationSelected: (_) {},
            barGradient: sheen,
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      final decoration =
          tester
                  .widget<Container>(
                    find
                        .ancestor(
                          of: indicator,
                          matching: find.byType(Container),
                        )
                        .last,
                  )
                  .decoration
              as ShapeDecoration;
      expect(decoration.gradient, sheen);
      // ShapeDecoration takes one fill or the other, never both.
      expect(decoration.color, isNull);
    });
  });

  group('accessibility', () {
    Widget withMedia(Widget child, MediaQueryData data) => MaterialApp(
      home: MediaQuery(
        data: data,
        child: Scaffold(
          body: Stack(
            children: [
              Positioned(left: 0, bottom: 0, width: 390, child: child),
            ],
          ),
        ),
      ),
    );

    Widget bar({bool? useSafeArea}) => CapsuleNavBar(
      destinations: destinations,
      activeIndex: 0,
      onDestinationSelected: (_) {},
      useSafeArea: useSafeArea,
    );

    testWidgets('floats its margin above the home indicator', (tester) async {
      const inset = EdgeInsets.only(bottom: 34);
      await tester.pumpWidget(
        withMedia(bar(), const MediaQueryData(viewPadding: inset)),
      );
      final lifted = rectOf(tester, indicator).bottom;

      await tester.pumpWidget(
        withMedia(
          bar(useSafeArea: false),
          const MediaQueryData(viewPadding: inset),
        ),
      );
      // Ignoring the inset drops the bar the full 34 back down over it.
      expect(rectOf(tester, indicator).bottom, lifted + 34);
    });

    testWidgets('stretches the scrim over the inset too', (tester) async {
      await tester.pumpWidget(
        withMedia(
          bar(),
          const MediaQueryData(viewPadding: EdgeInsets.only(bottom: 34)),
        ),
      );
      // The theme default is 56, plus the inset the bar now covers.
      expect(rectOf(tester, scrim).height, 56 + 34);
    });

    testWidgets('grows with the text scale, up to maxHeightScale', (
      tester,
    ) async {
      await tester.pumpWidget(withMedia(bar(), const MediaQueryData()));
      final plain = rectOf(tester, indicator).height;

      await tester.pumpWidget(
        withMedia(
          bar(),
          const MediaQueryData(textScaler: TextScaler.linear(1.4)),
        ),
      );
      expect(rectOf(tester, indicator).height, greaterThan(plain));

      // Past maxHeightScale (1.6 by default) the bar stops growing.
      await tester.pumpWidget(
        withMedia(
          bar(),
          const MediaQueryData(textScaler: TextScaler.linear(4)),
        ),
      );
      // The bar caps at 1.6x its 56; barPadding is not scaled with it.
      const padding = 8.0;
      expect(
        rectOf(tester, indicator).height,
        closeTo((plain + padding) * 1.6 - padding, 0.01),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('snaps the indicator when animations are disabled', (
      tester,
    ) async {
      var index = 0;
      await tester.pumpWidget(
        withMedia(
          StatefulBuilder(
            builder: (context, setState) => CapsuleNavBar(
              destinations: destinations,
              activeIndex: index,
              onDestinationSelected: (i) => setState(() => index = i),
            ),
          ),
          const MediaQueryData(disableAnimations: true),
        ),
      );
      final start = rectOf(tester, indicator).left;

      await tester.tap(find.text('Account'));
      await tester.pump();
      // No frames pumped past the tap: with motion reduced it is already there.
      expect(rectOf(tester, indicator).left, greaterThan(start));
    });

    testWidgets('takes focus and answers the keyboard', (tester) async {
      final taps = <int>[];
      await tester.pumpWidget(
        host(
          CapsuleNavBar(
            destinations: destinations,
            activeIndex: 0,
            onDestinationSelected: taps.add,
          ),
        ),
      );

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      expect(
        FocusManager.instance.primaryFocus?.context,
        isNotNull,
        reason: 'a destination should be reachable by keyboard',
      );

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(taps, isNotEmpty);
    });

    testWidgets('reports the focused destination to a screen reader', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        host(
          CapsuleNavBar(
            destinations: destinations,
            activeIndex: 0,
            onDestinationSelected: (_) {},
          ),
        ),
      );

      expect(
        tester.getSemantics(find.bySemanticsLabel('Home')),
        isNot(matchesSemantics(label: 'Home', isFocused: true)),
      );

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();

      expect(
        tester.getSemantics(find.bySemanticsLabel('Home')),
        matchesSemantics(
          label: 'Home',
          isButton: true,
          isSelected: true,
          isFocusable: true,
          isFocused: true,
          hasTapAction: true,
          hasSelectedState: true,
        ),
      );
      handle.dispose();
    });
  });

  group('glass', () {
    final glass = find.byKey(CapsuleNavBar.glassKey);

    testWidgets('draws no backdrop filter by default', (tester) async {
      await tester.pumpWidget(
        host(
          CapsuleNavBar(
            destinations: destinations,
            activeIndex: 0,
            onDestinationSelected: (_) {},
          ),
        ),
      );

      expect(glass, findsNothing);
    });

    testWidgets('frosts the bar when the theme asks for it', (tester) async {
      await tester.pumpWidget(
        host(
          CapsuleNavBar(
            destinations: destinations,
            activeIndex: 0,
            onDestinationSelected: (_) {},
          ),
          theme: const CapsuleNavBarTheme(
            barColor: Color(0x99111111),
            indicatorColor: Color(0xFF222222),
            selectedItemColor: Color(0xFF333333),
            unselectedItemColor: Color(0xFF444444),
            glass: true,
            glassBlur: 24,
          ),
        ),
      );

      expect(glass, findsOneWidget);
      expect(
        tester.widget<BackdropFilter>(glass).filter.toString(),
        contains('24.0'),
      );
    });

    testWidgets('the instance wins over the theme, both ways', (tester) async {
      const frosted = CapsuleNavBarTheme(
        barColor: Color(0x99111111),
        indicatorColor: Color(0xFF222222),
        selectedItemColor: Color(0xFF333333),
        unselectedItemColor: Color(0xFF444444),
        glass: true,
      );

      await tester.pumpWidget(
        host(
          CapsuleNavBar(
            destinations: destinations,
            activeIndex: 0,
            onDestinationSelected: (_) {},
            glass: false,
          ),
          theme: frosted,
        ),
      );
      expect(glass, findsNothing);

      await tester.pumpWidget(
        host(
          CapsuleNavBar(
            destinations: destinations,
            activeIndex: 0,
            onDestinationSelected: (_) {},
            glass: true,
            glassBlur: 8,
          ),
        ),
      );
      expect(glass, findsOneWidget);
      expect(
        tester.widget<BackdropFilter>(glass).filter.toString(),
        contains('8.0'),
      );
    });

    testWidgets('paints the fill over the blur, not under it', (tester) async {
      await tester.pumpWidget(
        host(
          CapsuleNavBar(
            destinations: destinations,
            activeIndex: 0,
            onDestinationSelected: (_) {},
            glass: true,
            barColor: const Color(0x99111111),
          ),
        ),
      );

      // Frosted glass is a translucent sheet laid *on* a blurred backdrop.
      // Painting the fill first would blur it along with the content behind.
      final fill = find
          .descendant(of: glass, matching: find.byType(DecoratedBox))
          .first;
      final decoration = tester.widget<DecoratedBox>(fill).decoration;
      expect(decoration, isA<ShapeDecoration>());
      expect((decoration as ShapeDecoration).color, const Color(0x99111111));
    });

    testWidgets('a gradient fill wins over the colour', (tester) async {
      const sheen = LinearGradient(
        colors: [Color(0xB8FFFFFF), Color(0x6BFFFFFF)],
      );
      await tester.pumpWidget(
        host(
          CapsuleNavBar(
            destinations: destinations,
            activeIndex: 0,
            onDestinationSelected: (_) {},
            glass: true,
            barColor: const Color(0x99111111),
            barGradient: sheen,
          ),
        ),
      );

      final fill = find
          .descendant(of: glass, matching: find.byType(DecoratedBox))
          .first;
      final decoration =
          tester.widget<DecoratedBox>(fill).decoration as ShapeDecoration;
      expect(decoration.gradient, sheen);
      // ShapeDecoration takes one or the other, never both.
      expect(decoration.color, isNull);
    });

    testWidgets('keeps its shadows outside the blur', (tester) async {
      const shadows = [BoxShadow(color: Color(0x33000000), blurRadius: 30)];
      await tester.pumpWidget(
        host(
          CapsuleNavBar(
            destinations: destinations,
            activeIndex: 0,
            onDestinationSelected: (_) {},
            glass: true,
          ),
          theme: const CapsuleNavBarTheme(
            barColor: Color(0x99111111),
            indicatorColor: Color(0xFF222222),
            selectedItemColor: Color(0xFF333333),
            unselectedItemColor: Color(0xFF444444),
            barShadows: shadows,
          ),
        ),
      );

      // The shadows ride on the box that owns the clip, above the filter.
      final outer = find
          .ancestor(of: glass, matching: find.byType(DecoratedBox))
          .first;
      final decoration =
          tester.widget<DecoratedBox>(outer).decoration as ShapeDecoration;
      expect(decoration.shadows, shadows);
      // …and that box paints no fill of its own, or it would be blurred.
      expect(decoration.color, isNull);
      expect(decoration.gradient, isNull);
    });

    testWidgets('keeps the bar its size and its labels', (tester) async {
      await tester.pumpWidget(
        host(
          CapsuleNavBar(
            destinations: destinations,
            activeIndex: 0,
            onDestinationSelected: (_) {},
            glass: true,
          ),
        ),
      );

      // The blur moved the padding inside the clip; the bar is laid out
      // exactly as it is without it.
      expect(find.text('Home'), findsOneWidget);
      expect(rectOf(tester, indicator).width, closeTo(70, 0.01));
    });
  });

  group('NavBarDestination', () {
    test('falls back to the line icon when no fill icon is given', () {
      const destination = NavBarDestination(
        label: 'Home',
        lineIcon: Icons.home_outlined,
      );

      expect(destination.fillIcon, Icons.home_outlined);
      expect(destination.iconFor(selected: true), Icons.home_outlined);
    });

    test('picks the icon for the state', () {
      const destination = NavBarDestination(
        label: 'Home',
        lineIcon: Icons.home_outlined,
        fillIcon: Icons.home,
      );

      expect(destination.iconFor(selected: true), Icons.home);
      expect(destination.iconFor(selected: false), Icons.home_outlined);
    });

    test('compares by value', () {
      const a = NavBarDestination(label: 'Home', lineIcon: Icons.home);
      const b = NavBarDestination(label: 'Home', lineIcon: Icons.home);
      const c = NavBarDestination(label: 'Away', lineIcon: Icons.home);

      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(c));
    });
  });

  group('CapsuleNavBarTheme', () {
    const theme = CapsuleNavBarTheme(
      barColor: Color(0xFF111111),
      indicatorColor: Color(0xFF222222),
      selectedItemColor: Color(0xFF333333),
      unselectedItemColor: Color(0xFF444444),
    );

    test('copyWith carries the bar gradient', () {
      const sheen = LinearGradient(
        colors: [Color(0xFF000000), Color(0xFFFFFFFF)],
      );
      final copy = theme.copyWith(barGradient: sheen);

      expect(theme.barGradient, isNull);
      expect(copy.barGradient, sheen);
      expect(copy.copyWith().barGradient, sheen);
    });

    test('copyWith carries the glass fields', () {
      final copy = theme.copyWith(glass: true, glassBlur: 30);

      expect(copy.glass, isTrue);
      expect(copy.glassBlur, 30);
      // Unset on the original, and left alone by a copyWith that omits them.
      expect(theme.glass, isFalse);
      expect(theme.glassBlur, 20);
      expect(copy.copyWith().glass, isTrue);
    });

    test('lerp snaps glass at the midpoint and eases its blur', () {
      final frosted = theme.copyWith(glass: true, glassBlur: 40);

      expect(theme.lerp(frosted, 0.25).glass, isFalse);
      expect(theme.lerp(frosted, 0.75).glass, isTrue);
      expect(theme.lerp(frosted, 0.5).glassBlur, 30);
    });

    test('copyWith keeps unset fields', () {
      final copy = theme.copyWith(indicatorColor: const Color(0xFF999999));

      expect(copy.indicatorColor, const Color(0xFF999999));
      expect(copy.barColor, theme.barColor);
      expect(copy.height, theme.height);
    });

    test('lerp interpolates colours and metrics', () {
      final other = theme.copyWith(height: 100, itemWidth: 100);
      final mid = theme.lerp(other, 0.5);

      expect(mid.height, (theme.height + 100) / 2);
      expect(mid.itemWidth, (theme.itemWidth + 100) / 2);
    });

    test('lerp with null returns itself', () {
      expect(theme.lerp(null, 0.5), same(theme));
    });

    test('colorFor follows the selected state', () {
      expect(theme.colorFor(selected: true), theme.selectedItemColor);
      expect(theme.colorFor(selected: false), theme.unselectedItemColor);
    });

    test('smoothCorners picks the shape', () {
      expect(theme.resolvedBarShape, isA<RoundedSuperellipseBorder>());
      expect(
        theme.copyWith(smoothCorners: false).resolvedBarShape,
        isA<RoundedRectangleBorder>(),
      );
    });

    test('an explicit shape wins over the radius', () {
      const shape = StadiumBorder();

      expect(theme.copyWith(barShape: shape).resolvedBarShape, shape);
      expect(
        theme.copyWith(indicatorShape: shape).resolvedIndicatorShape,
        shape,
      );
    });

    testWidgets('of falls back to a scheme-derived palette', (tester) async {
      late CapsuleNavBarTheme resolved;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              resolved = CapsuleNavBarTheme.of(context);
              return const SizedBox();
            },
          ),
        ),
      );

      final scheme = ThemeData().colorScheme;
      expect(resolved.indicatorColor, scheme.primaryContainer);
    });

    test('compares by value, shadow list included', () {
      const a = CapsuleNavBarTheme(
        barColor: Color(0xFF101010),
        indicatorColor: Color(0xFF202020),
        selectedItemColor: Color(0xFF303030),
        unselectedItemColor: Color(0xFF404040),
        barShadows: [BoxShadow(color: Color(0x33000000), blurRadius: 30)],
      );
      const b = CapsuleNavBarTheme(
        barColor: Color(0xFF101010),
        indicatorColor: Color(0xFF202020),
        selectedItemColor: Color(0xFF303030),
        unselectedItemColor: Color(0xFF404040),
        barShadows: [BoxShadow(color: Color(0x33000000), blurRadius: 30)],
      );

      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(a.copyWith(glassBlur: 40)));
      expect(a, isNot(a.copyWith(useSafeArea: false)));
      expect(
        a,
        isNot(a.copyWith(barShadows: const [BoxShadow(blurRadius: 1)])),
      );
    });

    test('heightFor caps the growth at maxHeightScale', () {
      const theme = CapsuleNavBarTheme(
        barColor: Color(0xFF101010),
        indicatorColor: Color(0xFF202020),
        selectedItemColor: Color(0xFF303030),
        unselectedItemColor: Color(0xFF404040),
        height: 50,
        maxHeightScale: 1.5,
      );

      expect(theme.heightFor(TextScaler.noScaling), 50);
      expect(theme.heightFor(const TextScaler.linear(1.2)), closeTo(60, 0.01));
      expect(theme.heightFor(const TextScaler.linear(3)), 75);
      // A scale below 1 never shrinks the bar.
      expect(theme.heightFor(const TextScaler.linear(0.5)), 50);
    });

    test('describes itself for the devtools', () {
      const theme = CapsuleNavBarTheme(
        barColor: Color(0xFF101010),
        indicatorColor: Color(0xFF202020),
        selectedItemColor: Color(0xFF303030),
        unselectedItemColor: Color(0xFF404040),
        glass: true,
      );
      final description = theme.toString();

      expect(description, contains('barColor'));
      expect(description, contains('frosted'));
    });

    testWidgets('of returns the registered extension', (tester) async {
      late CapsuleNavBarTheme resolved;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(extensions: const [theme]),
          home: Builder(
            builder: (context) {
              resolved = CapsuleNavBarTheme.of(context);
              return const SizedBox();
            },
          ),
        ),
      );

      expect(resolved.barColor, theme.barColor);
    });
  });

  group('regressions and badges', () {
    testWidgets('an unrelated rebuild does not snap a tap back', (
      tester,
    ) async {
      late StateSetter rebuild;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                rebuild = setState;
                return Stack(
                  children: [
                    Positioned(
                      left: 0,
                      bottom: 0,
                      width: 390,
                      // The host is still mid-navigation: index unchanged.
                      child: CapsuleNavBar(
                        destinations: destinations,
                        activeIndex: 0,
                        onDestinationSelected: (_) {},
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      );
      await tester.tap(find.text('Search'));
      await tester.pumpAndSettle();
      final tapped = rectOf(tester, indicator).left;

      rebuild(() {});
      await tester.pumpAndSettle();
      expect(rectOf(tester, indicator).left, tapped);
    });

    testWidgets('does not fill a bounded slot such as bottomNavigationBar', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: const SizedBox.expand(key: Key('body')),
            bottomNavigationBar: CapsuleNavBar(
              destinations: destinations,
              activeIndex: 0,
              onDestinationSelected: (_) {},
            ),
          ),
        ),
      );
      expect(tester.getSize(find.byType(CapsuleNavBar)).height, lessThan(120));
      expect(
        tester.getSize(find.byKey(const Key('body'))).height,
        greaterThan(0),
      );
    });

    testWidgets('draws a badge only while showBadge is set', (tester) async {
      Widget bar({required bool show}) => host(
        CapsuleNavBar(
          destinations: [
            NavBarDestination(
              label: 'Inbox',
              lineIcon: Icons.mail_outline,
              showBadge: show,
              badgeLabel: '3',
            ),
          ],
          activeIndex: 0,
          onDestinationSelected: (_) {},
        ),
      );

      await tester.pumpWidget(bar(show: false));
      expect(find.byType(Badge), findsNothing);

      await tester.pumpWidget(bar(show: true));
      expect(find.byType(Badge), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
    });

    test('badge fields take part in equality', () {
      const a = NavBarDestination(label: 'A', lineIcon: Icons.home);
      const b = NavBarDestination(
        label: 'A',
        lineIcon: Icons.home,
        showBadge: true,
      );
      expect(a, isNot(b));
      expect(a.hashCode, isNot(b.hashCode));
    });
  });

  group('semantics and unsetting', () {
    testWidgets('announces the tab position and roles', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        host(
          CapsuleNavBar(
            destinations: destinations,
            activeIndex: 0,
            onDestinationSelected: (_) {},
          ),
        ),
      );
      final data = tester.getSemantics(find.text('Search')).getSemanticsData();
      expect(data.label, 'Search');
      expect(data.hint, 'Tab 2 of 3');
      expect(data.role, SemanticsRole.tab);
      handle.dispose();
    }, variant: TargetPlatformVariant.only(TargetPlatform.android));

    test('copyWith can unset the nullable fields', () {
      const theme = CapsuleNavBarTheme(
        barColor: Color(0xFF111111),
        indicatorColor: Color(0xFF222222),
        selectedItemColor: Color(0xFF333333),
        unselectedItemColor: Color(0xFF444444),
        barGradient: LinearGradient(
          colors: [Color(0xFF000000), Color(0xFFFFFFFF)],
        ),
        scrimColor: Color(0xFF555555),
        fontFamily: 'Roboto',
      );
      final cleared = theme.copyWith(
        clearBarGradient: true,
        clearScrimColor: true,
        clearFontFamily: true,
      );
      expect(cleared.barGradient, isNull);
      expect(cleared.scrimColor, isNull);
      expect(cleared.fontFamily, isNull);
      expect(theme.copyWith().scrimColor, theme.scrimColor);
    });

    testWidgets('a bar colour wins over the theme gradient', (tester) async {
      const sheen = LinearGradient(
        colors: [Color(0xFF000000), Color(0xFFFFFFFF)],
      );
      await tester.pumpWidget(
        host(
          CapsuleNavBar(
            destinations: destinations,
            activeIndex: 0,
            onDestinationSelected: (_) {},
            barColor: const Color(0xFFFF0000),
          ),
          theme: const CapsuleNavBarTheme(
            barColor: Color(0xFF111111),
            barGradient: sheen,
            indicatorColor: Color(0xFF222222),
            selectedItemColor: Color(0xFF333333),
            unselectedItemColor: Color(0xFF444444),
          ),
        ),
      );
      final decoration =
          tester
                  .widget<Container>(
                    find
                        .descendant(
                          of: find.byType(CapsuleNavBar),
                          matching: find.byType(Container),
                        )
                        .last,
                  )
                  .decoration
              as ShapeDecoration;
      expect(decoration.color, const Color(0xFFFF0000));
      expect(decoration.gradient, isNull);
    });
  });

  group('disabled destination', () {
    testWidgets('ignores taps and is announced as disabled', (tester) async {
      final taps = <int>[];
      await tester.pumpWidget(
        host(
          CapsuleNavBar(
            destinations: const [
              NavBarDestination(label: 'Home', lineIcon: Icons.home_outlined),
              NavBarDestination(
                label: 'Locked',
                lineIcon: Icons.lock_outline,
                enabled: false,
              ),
            ],
            activeIndex: 0,
            onDestinationSelected: taps.add,
          ),
        ),
      );
      await tester.tap(find.text('Locked'));
      await tester.pump();
      expect(taps, isEmpty);
      await tester.tap(find.text('Home'));
      expect(taps, [0]);
      expect(
        tester.getSemantics(find.text('Locked')),
        isSemantics(label: 'Locked', hasEnabledState: true, isEnabled: false),
      );
    });
  });
}
