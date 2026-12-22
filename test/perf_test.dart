import 'package:capsule_nav_bar/capsule_nav_bar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('a distance-scaled duration change rebuilds two tiles only', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: CapsuleNavBar(
          destinations: [
            for (final l in ['A', 'B', 'C', 'D'])
              NavBarDestination(label: l, lineIcon: Icons.home),
          ],
          activeIndex: 0,
          distanceScaledDuration: true,
          onDestinationSelected: (_) {},
        ),
      ),
    );
    final built = <int>[];
    CapsuleNavBar.debugOnTileBuild = built.add;
    addTearDown(() => CapsuleNavBar.debugOnTileBuild = null);
    await tester.tap(find.text('C'));
    await tester.pump();
    expect(built.toSet(), {0, 2});
  });
}
