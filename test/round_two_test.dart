import 'package:capsule_nav_bar/capsule_nav_bar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Widget host(Widget child) => MaterialApp(
    home: Scaffold(
      body: Stack(
        children: [Positioned(left: 0, bottom: 0, width: 390, child: child)],
      ),
    ),
  );

  const dests = [
    NavBarDestination(label: 'Home', lineIcon: Icons.home_outlined),
    NavBarDestination(label: 'Search', lineIcon: Icons.search),
    NavBarDestination(label: 'Account', lineIcon: Icons.person),
  ];

  group('showLabels', () {
    testWidgets('false draws icons only', (tester) async {
      await tester.pumpWidget(
        host(
          CapsuleNavBar(
            destinations: dests,
            activeIndex: 0,
            onDestinationSelected: (_) {},
            showLabels: false,
          ),
        ),
      );
      expect(find.text('Home'), findsNothing);
      expect(find.byIcon(Icons.search), findsOneWidget);
      // The label is still announced, and shown as the long-press tooltip.
      expect(find.bySemanticsLabel('Search'), findsOneWidget);
      expect(find.byTooltip('Search'), findsOneWidget);
    });

    testWidgets('defaults to showing labels', (tester) async {
      await tester.pumpWidget(
        host(
          CapsuleNavBar(
            destinations: dests,
            activeIndex: 0,
            onDestinationSelected: (_) {},
          ),
        ),
      );
      expect(find.text('Home'), findsOneWidget);
    });
  });

  group('iconBuilder', () {
    testWidgets('replaces the icon and receives selection, colour, size', (
      tester,
    ) async {
      final calls = <String>[];
      await tester.pumpWidget(
        host(
          CapsuleNavBar(
            destinations: dests,
            activeIndex: 1,
            onDestinationSelected: (_) {},
            selectedItemColor: const Color(0xFF112233),
            iconBuilder: (context, destination, selected, color, size) {
              if (selected) {
                calls.add('${destination.label}:$color:$size');
              }
              return SizedBox(
                key: Key('icon-${destination.label}-$selected'),
                width: size,
                height: size,
              );
            },
          ),
        ),
      );
      expect(find.byType(Icon), findsNothing);
      expect(find.byKey(const Key('icon-Search-true')), findsOneWidget);
      expect(find.byKey(const Key('icon-Home-false')), findsOneWidget);
      expect(calls.single, startsWith('Search:${const Color(0xFF112233)}'));
    });

    testWidgets('still wears the badge', (tester) async {
      await tester.pumpWidget(
        host(
          CapsuleNavBar(
            destinations: const [
              NavBarDestination(
                label: 'Home',
                lineIcon: Icons.home,
                badgeCount: 3,
              ),
            ],
            activeIndex: 0,
            onDestinationSelected: (_) {},
            iconBuilder: (_, _, _, _, size) => SizedBox.square(dimension: size),
          ),
        ),
      );
      expect(find.text('3'), findsOneWidget);
    });
  });

  group('onSelectedDoubleTap', () {
    testWidgets('fires only for a double tap on the selected destination', (
      tester,
    ) async {
      final doubled = <int>[];
      final selected = <int>[];
      await tester.pumpWidget(
        host(
          CapsuleNavBar(
            destinations: dests,
            activeIndex: 1,
            onDestinationSelected: selected.add,
            onSelectedDoubleTap: doubled.add,
          ),
        ),
      );
      await tester.tap(find.text('Search'));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.text('Search'));
      await tester.pumpAndSettle();
      expect(doubled, [1]);

      // Unselected: a double tap is two plain taps, never the callback.
      selected.clear();
      await tester.tap(find.text('Home'));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      expect(doubled, [1]);
      expect(selected, [0, 0]);
    });

    testWidgets('without it a tap is reported at once', (tester) async {
      final selected = <int>[];
      await tester.pumpWidget(
        host(
          CapsuleNavBar(
            destinations: dests,
            activeIndex: 1,
            onDestinationSelected: selected.add,
          ),
        ),
      );
      await tester.tap(find.text('Search'));
      await tester.pump();
      expect(selected, [1]);
    });
  });
}
