# capsule_nav_bar

<p align="center">
  <a href="https://ctrlaltdev.me/capsule_nav_bar/">
    <img src="https://img.shields.io/badge/%E2%96%B6_LIVE_DEMO-Try_it_in_your_browser-0175C2?style=for-the-badge&logo=flutter&logoColor=white&labelColor=0F172A" alt="Live demo: try it in your browser" height="44">
  </a>
</p>

[![pub package](https://img.shields.io/pub/v/capsule_nav_bar.svg)](https://pub.dev/packages/capsule_nav_bar)
[![pub points](https://img.shields.io/pub/points/capsule_nav_bar)](https://pub.dev/packages/capsule_nav_bar/score)
[![pub likes](https://img.shields.io/pub/likes/capsule_nav_bar)](https://pub.dev/packages/capsule_nav_bar/score)
[![CI](https://github.com/CtrlAltDevelop/capsule_nav_bar/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/CtrlAltDevelop/capsule_nav_bar/actions/workflows/ci.yml?query=branch%3Amain)
[![license: BSD-3-Clause](https://img.shields.io/badge/license-BSD--3--Clause-blue.svg)](https://github.com/CtrlAltDevelop/capsule_nav_bar/blob/main/LICENSE)
[![live demo](https://img.shields.io/badge/demo-live-brightgreen)](https://ctrlaltdev.me/capsule_nav_bar/)
[![Dart](https://img.shields.io/badge/Dart-%5E3.12-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![Flutter](https://img.shields.io/badge/Flutter-%E2%89%A53.44-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![last commit](https://img.shields.io/github/last-commit/CtrlAltDevelop/capsule_nav_bar/main)](https://github.com/CtrlAltDevelop/capsule_nav_bar/commits/main)

A bottom navigation bar that **floats over the content** as a rounded capsule,
its selection marked by a **pill that slides** between destinations. Each
destination carries two icons — a line weight and a filled one — and the bar
swaps them as the pill arrives.

Material comes from the **`material_ui`** package rather than from
`package:flutter/material.dart`, so your app has to be on `material_ui` too —
its `ThemeData` and `ColorScheme` are not the framework's. Beyond that the bar
asks nothing of you: no assets, no localisations, no icon pack, no other
pub.dev dependency. Colours, shapes and metrics come from a `ThemeExtension`
you register, and with none registered it derives a palette from the ambient
`ColorScheme`.

![Tapping through destinations: the pill slides and the icons fill](screenshots/nav.gif)

The bar over page content, in light and dark, with the scrim fading that content
out underneath it:

![The bar over content, light and dark](screenshots/bar.png)

And the pill at three selections — the selected destination is drawn in its
filled icon, the rest in their line icon:

![The pill at three selections](screenshots/states.png)

Set `activeLabelOnly` and only the selected destination keeps its label: its
tab widens and its label grows, while the others shrink to a larger icon, so a
long title such as "Social Trade" fits. The icon and label scales, the gap and
the width share are all theme fields (`activeIconScale`, `inactiveIconScale`,
`activeLabelScale`, `activeLabelSpacing`, `activeItemFlex`) that the widget can
override.

![Active label only, at three selections](screenshots/active_label_only.png)

And in motion — the tab widens, the label folds in and the icons resize as the
selection moves:

![Active label only, animated](screenshots/active_label_only.gif)

The gap between destinations (`itemSpacing`) and between an icon and its label
(`iconLabelSpacing`) are plain arguments on the widget, and fields on the
theme for an app-wide value:

```dart
CapsuleNavBar(
  destinations: destinations,
  activeIndex: _index,
  onDestinationSelected: (i) => setState(() => _index = i),
  itemSpacing: 6,
  iconLabelSpacing: 2,
  activeItemWidth: 90, // optional: widen the selected destination
)
```

## Install

```bash
flutter pub add capsule_nav_bar
```

Or add it to `pubspec.yaml` yourself — it is a runtime dependency:

```yaml
dependencies:
  capsule_nav_bar: ">=1.8.0 <2.0.0"
  material_ui: ">=1.0.0 <2.0.0"
```

then:

```bash
flutter pub get
```

## Use

The bar is driven by you: it reports the tapped index and you decide what that
means.

```dart
CapsuleNavBar(
  destinations: const [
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
  ],
  activeIndex: _index,
  onDestinationSelected: (i) => setState(() => _index = i),
)
```

Icons come from wherever you like — the bar takes plain `IconData`. Material's
outlined and filled variants pair up directly, as does any other family
shipping two weights, which gives the filled-on-select look for free; with only
one weight to hand, leave `fillIcon` off and it is used for both.

The bar is built to **overlap** what it sits above, so put it at the bottom of a
`Stack` over your content rather than in `Scaffold.bottomNavigationBar`:

```dart
Scaffold(
  body: Stack(
    children: [
      content,
      Positioned(
        left: 0,
        right: 0,
        bottom: 0,
        child: CapsuleNavBar(...),
      ),
    ],
  ),
)
```

It sizes itself to `destinations.length * itemWidth`, centred in the width it is
given, and shrinks its destinations only when that width cannot hold them.

### Badges

Set `showBadge` on a destination for a dot on its icon, and `badgeLabel` for a
short text — an unread count — inside it:

```dart
const NavBarDestination(
  label: 'Inbox',
  lineIcon: Icons.mail_outline,
  fillIcon: Icons.mail,
  showBadge: true,
  badgeLabel: '3',
)
```

### Disabled destinations

`enabled: false` dims a destination and takes it out of play: taps and the
keyboard are ignored, `onDestinationSelected` is never called for it, and
screen readers announce it as disabled.

```dart
const NavBarDestination(
  label: 'Pro',
  lineIcon: Icons.lock_outline,
  enabled: false,
)
```

### With a router

`onDestinationSelected` owns the navigation, so a `StatefulNavigationShell`
drops straight in. The bar highlights the tap before calling you, so it answers
the touch even while the branch switch is in flight, and an out-of-range
`activeIndex` — the `-1` a router reports between branches — leaves the
highlight where it is instead of blinking it off.

```dart
CapsuleNavBar(
  destinations: destinations,
  activeIndex: shell.currentIndex,
  // Re-tapping the active destination resets that branch to its root.
  onDestinationSelected: (i) =>
      shell.goBranch(i, initialLocation: i == shell.currentIndex),
)
```

## More ways to use the bar

```dart
CapsuleNavBar(
  axis: Axis.vertical,            // a rail: stacked, the pill slides down
  distanceScaledDuration: true,   // `duration` is per step travelled
  hapticFeedback: true,           // selection click when the selection changes
  destinations: const [
    NavBarDestination(
      label: 'Inbox',
      lineIcon: Icons.inbox_outlined,
      badgeCount: 120,            // shows "99+"; hidden at 0
      badgeMaxCount: 99,
      menuItems: [                // opened by a long press
        NavBarMenuItem(label: 'Mark all read', onSelected: markAllRead),
      ],
    ),
    // ...
  ],
  activeIndex: _index,
  onDestinationSelected: (i) => setState(() => _index = i),
)
```

A destination with `menuItems` shows them in a menu on long press (its
`tooltip` is then not used). Only the tiles whose look changed rebuild when the
selection moves. The rail honours RTL like the horizontal bar does.

## Theming

Register `CapsuleNavBarTheme` as a `ThemeExtension` and every bar in the app
follows your light and dark themes:

```dart
MaterialApp(
  theme: ThemeData(
    extensions: [
      CapsuleNavBarTheme(
        barColor: palette.surface.withValues(alpha: 0.8),
        indicatorColor: palette.primaryLight,
        selectedItemColor: palette.primary,
        unselectedItemColor: palette.textMuted,
        labelStyle: typography.captionMedium,
        barShadows: [BoxShadow(color: palette.shadow, blurRadius: 10)],
        scrimColor: palette.surface,
      ),
    ],
  ),
);
```

Anything on the theme can also be set per instance, and the instance wins:

```dart
CapsuleNavBar(
  destinations: destinations,
  activeIndex: _index,
  onDestinationSelected: _onSelected,
  indicatorColor: Colors.amber,
  itemWidth: 64,
  showScrim: false,
)
```

The knobs, in short:

| | |
|---|---|
| **Colours** | `barColor`, `barGradient`, `indicatorColor`, `selectedItemColor`, `unselectedItemColor`, `scrimColor` |
| **Type** | `labelStyle`, `selectedLabelStyle`, `fontFamily` |
| **Shape** | `barRadius`, `indicatorRadius`, `barShape`, `indicatorShape`, `smoothCorners`, `barShadows` |
| **Glass** | `glass`, `glassBlur` |
| **Metrics** | `height`, `itemWidth`, `iconSize`, `iconLabelSpacing`, `barPadding`, `itemPadding`, `margin`, `scrimHeight` |

### Centre action and overflow

`centerAction` docks a button of your own in the middle of the destinations; it
takes no index. `maxVisibleDestinations` caps the slots: the last one becomes
`moreDestination`, which opens a menu of the rest. `activeIndex` and
`onDestinationSelected` keep indexing the full `destinations` list.

### Gestures, keys and scrolling

- `dragToSelect` slides the indicator under a finger dragged along the bar.
- `arrowKeyNavigation` lets the arrow keys, Home and End change the selection
  while a destination has focus.
- `hideOnScrollController` takes your page's `ScrollController`: the bar slides
  away while scrolling down and returns on scrolling up.

### Behaviour

```dart
CapsuleNavBar(
  destinations: destinations,
  activeIndex: _index,
  onDestinationSelected: (i) => setState(() => _index = i),
  // Return false to keep the selection where it is.
  canSelect: (i) => i != 2 || signedIn,
  // Long press on a destination that has no menuItems.
  onDestinationLongPress: (i) => showShortcuts(i),
  // Tapping the selected destination again scrolls its page to the top.
  reselectScrollController: (i) => scrollControllers[i],
  visible: !fullScreen,
  hideWhenKeyboardVisible: true,
)
```

`canSelect` is not asked about changes you make to `activeIndex` yourself.
`hideWhenKeyboardVisible` works inside a `Scaffold` body too.

### Layout

- `expandWidth` fills the width instead of sizing to `itemWidth`.
- `alignment` places the capsule, e.g. `AlignmentDirectional.centerEnd`.
- `leading` and `trailing` float your own widgets (a search button) beside the
  capsule, or above and below a rail. As with `centerAction`, the bar then drops
  its tab-bar semantics role.

### Custom drawing

`iconBuilder` draws the icons, `labelBuilder` the labels and `indicatorBuilder`
the indicator:

```dart
CapsuleNavBar(
  // …
  labelBuilder: (context, destination, selected, style) =>
      Text(destination.label.toUpperCase(), style: style, maxLines: 1),
  indicatorBuilder: (context, index) => const DecoratedBox(
    decoration: ShapeDecoration(color: Colors.amber, shape: StadiumBorder()),
  ),
)
```

### Updating a destination

`copyWith` changes one field, such as a live unread count. `badgeColor` colours
one destination's badge, `badgeSemanticLabel` says what it means to a screen
reader, and `hideBadgeWhenSelected` hides the badge of the page being viewed.
Menu entries take an `icon`.

```dart
destinations[0] = destinations[0].copyWith(
  badgeCount: unread,
  badgeSemanticLabel: '$unread unread messages',
);
```

### Indicator and badges

`indicatorStyle` draws the selection as a `pill` (the default), an `underline`
or a `dot`. `indicatorGradient` and `indicatorShadows` fill and lift it.
`animateBadges` scales badges in and out, and between counts.
`badgeColor`, `badgeTextColor` and `badgeTextStyle` restyle the badges, and a
destination's `accentColor` colours it (and an underline or dot) while selected.

### Corners

By default the bar's corners are a **superellipse** — the smoothed, iOS-style
squircle — drawn by the framework's `RoundedSuperellipseBorder` and rasterised
by the engine, so it costs no more than a plain rounded rectangle. Set
`smoothCorners: false` for circular arcs.

For corner geometry the framework does not ship, hand over a whole
`ShapeBorder` and keep that dependency in your own pubspec:

```dart
CapsuleNavBarTheme(
  // …
  barShape: SmoothRectangleBorder(
    borderRadius: SmoothBorderRadius(cornerRadius: 32, cornerSmoothing: 1),
  ),
);
```

### Glass

Set `glass: true` and the bar frosts what passes beneath it — a backdrop blur
clipped to the capsule, under a translucent fill:

```dart
CapsuleNavBarTheme(
  glass: true,
  glassBlur: 24,
  // The frost only shows through a see-through bar.
  barColor: palette.surface.withValues(alpha: 0.6),
  // …
);
```

The order the layers go down in is the whole trick, and it is the one the
platform chrome uses: shadow, then the clip, then the blur, then the fill and
the border on top of it. A fill painted *underneath* the blur would be smeared
along with the content behind and lose its edge; on top, it reads as a
translucent sheet laid over a blurred backdrop. Which is why the fill has to be
**translucent** — an opaque `barColor` hides the frost completely — and why
`barShadows`, painted outside the clip, are never smeared.

For the diagonal sheen a real glass surface catches, give it a gradient
instead; `barGradient` wins over `barColor`:

```dart
CapsuleNavBarTheme(
  glass: true,
  barGradient: LinearGradient(
    begin: AlignmentDirectional.topStart,
    end: AlignmentDirectional.bottomEnd,
    colors: [
      palette.surface.withValues(alpha: 0.72),
      palette.surface.withValues(alpha: 0.42),
    ],
  ),
  // A hairline around the capsule separates it from what it floats over.
  barShape: RoundedSuperellipseBorder(
    borderRadius: BorderRadius.circular(999),
    side: BorderSide(color: palette.border),
  ),
);
```

A `BackdropFilter` is not free on low-end devices, which is why this is off by
default; `glass: false` gives you back a plain translucent bar.

### The scrim

Because the bar overlaps the content, it fades a gradient up behind itself to
keep scrolling text from running into it. Set `scrimColor` to your page
background to switch it on — usually the same colour as `barColor` at full
opacity — and `scrimHeight` for how far up it reaches. Pass `showScrim: false`
to drop it for one bar.

### The safe area

The bar keeps clear of the system inset at the bottom of the screen — the home
indicator, or a gesture bar — by adding it under `margin`, so the bar floats the
full margin above the inset rather than sitting on top of it. Set
`useSafeArea: false` when the bar is already inside a `SafeArea`, or when it is
not at the bottom of the screen at all.

## Accessibility & RTL

- Every destination is a `Semantics` button carrying its selected state, with a
  `semanticLabel` per destination when the visible label is too terse to read
  aloud.
- Destinations take keyboard focus in the traversal order and answer Enter and
  Space, and show a hover, focus and pressed state clipped to the pill's own
  shape.
- Destinations are 48 dp tall at the default `height`, meeting the minimum tap
  target.
- The bar grows with the platform's text scale so large labels are not
  ellipsized, up to `maxHeightScale` (1.6x by default) times its `height`. Set
  it to `1` to pin the bar and let long labels ellipsize instead.
- With "reduce motion" set the indicator snaps to the selection rather than
  sliding to it.
- The indicator is positioned with `AlignmentDirectional`, so it starts from the
  right and slides leftwards under `TextDirection.rtl`. Destination order, the
  badge corner (top-left), the rail and the long-press menu are covered by RTL
  widget tests.

## Example

`example/` is a runnable app: the bar over scrolling content, in light and dark,
LTR and RTL.

```bash
cd example && flutter run
```

The images above are rendered from the real widgets, so they can be regenerated
whenever the bar changes:

```bash
cd example && flutter test --update-goldens test/screenshots_test.dart && flutter test tool/record_nav_gif.dart
```

## Contributing

CI runs on every pull request into `main`: formatting, analysis, the test suite,
the example's own tests, and a `pub publish` dry run. The same steps run
locally:

```bash
dart format --output=none --set-exit-if-changed lib test example/lib example/test example/tool && flutter analyze && flutter test
```

The widget's goldens live in `test/goldens/` and are tagged, so they are
compared on one platform only — rasterisation differs between them, and a
golden rendered elsewhere would fail on pixels nobody changed. Regenerate them
after any deliberate visual change:

```bash
flutter test --update-goldens --tags golden
```

## Licence

BSD-3-Clause — see [LICENSE](LICENSE).
