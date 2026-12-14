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
}
