# Changelog

## 1.8.0 - 2026-12-30

Everything new is opt-in.

- **Added:** `onDestinationLongPress` — long press on a destination without a
  menu.
- **Added:** `canSelect` — veto a selection, e.g. a page behind a sign-in.
- **Added:** `visible` — slide the bar away and back from code.
- **Added:** `hideWhenKeyboardVisible`.
- **Added:** `expandWidth` — a horizontal bar fills the width it is given.
- **Added:** `alignment` — where the capsule sits across that width.
- **Added:** `leading` / `trailing` — widgets floating beside the capsule.
- **Added:** `indicatorBuilder` (`NavBarIndicatorBuilder`) — a custom indicator.
- **Added:** `labelBuilder` (`NavBarLabelBuilder`) — custom labels.
- **Added:** `reselectScrollController` — re-tapping scrolls the page to its
  start.
- **Added:** `hideBadgeWhenSelected`.
- **Added:** `NavBarDestination.badgeColor` and `badgeSemanticLabel`.
- **Added:** `NavBarDestination.copyWith`.
- **Added:** `NavBarMenuItem.icon`.
- **Fixed:** with `arrowKeyNavigation` and an overflow menu, a key press threw a
  `RangeError` while the highlight was out of range.
- **Fixed:** `arrowKeyNavigation` took arrows pressed with Alt, Ctrl or Meta,
  such as the browser's Back shortcut.
- **Fixed:** `moreDestination`'s `badgeCount`, `badgeMaxCount` and `enabled`
  were ignored.
- **Fixed:** a rail shorter than it wants drew the indicator and read drags at
  the wrong places; `itemSpacing` too large for a rail's height is now dropped,
  as on a bar.
- **Fixed:** under `distanceScaledDuration`, the first slide from an
  out-of-range `activeIndex` was timed one step too long.
- **Performance:** the overflow tile is no longer rebuilt on every bar build,
  and hiding on scroll no longer rebuilds the bar (so `iconBuilder` icons are
  not rebuilt for it either).

## 1.7.1

No change to the package's API or behaviour.

- Search engines: canonical URL, clearer title, description and introduction on the published web page.
- CI: updated the GitHub Actions versions used by the workflows.

## 1.7.0

- **Added:** `hideOnScrollController` — the bar hides while scrolling down.
- **Added:** `centerAction` — a button docked between destinations (the bar then
  drops its tab-bar semantics role).
- **Added:** `dragToSelect` — drag along the bar to slide the pill and select.
- **Added:** `badgeColor`, `badgeTextColor`, `badgeTextStyle` theme fields.
- **Added:** `NavBarDestination.accentColor`.
- **Added:** `indicatorGradient` and `indicatorShadows`.
- **Added:** `indicatorStyle` (`NavBarIndicatorStyle`): pill, underline, dot.
- **Added:** `maxVisibleDestinations` / `moreDestination` — a "More" overflow
  menu; `NavBarMenuItem.enabled`.
- **Added:** `arrowKeyNavigation` — arrows, Home and End change the selection.
- **Added:** `animateBadges`.
- **Fixed:** a replaced `onSelectedDoubleTap` was ignored.
- **Fixed:** icons from a stable `iconBuilder` that reads outside state went
  stale. Behaviour change: tiles with an `iconBuilder` now rebuild with the bar.
- **Fixed:** screen readers can open the long-press menu.
- **Fixed:** after the destinations shrank, index 0 was highlighted instead of a
  valid `activeIndex`.
- **Fixed:** an `itemSpacing` too large for the width threw a layout error; the
  gaps are now dropped.
- **Performance:** a step-count change under `distanceScaledDuration` no longer
  rebuilds every tile, and the theme is deep-compared once per build.

## 1.6.0

- **Tested:** RTL audit — destination order, indicator slide (also in the uneven
  layout), badge corner, rail and long-press menu are covered by `rtl_test.dart`;
  no mirroring bugs were found.
- **Added:** `CapsuleNavBar.showLabels` — `false` draws an icon-only bar.
- **Added:** `CapsuleNavBar.iconBuilder` — custom or animated destination icons.
- **Added:** `CapsuleNavBar.onSelectedDoubleTap` — double tap on the selected
  destination (e.g. scroll to top); a single tap on it waits ~300 ms while set.
- **Added:** `NavBarDestination.badgeCount` / `badgeMaxCount` — a numeric badge
  that caps as `99+` and hides at zero (`showBadge` / `badgeLabel` still work).
- **Added:** `CapsuleNavBar.distanceScaledDuration` — `duration` applies per
  step, so a longer slide takes proportionally longer.
- **Added:** `CapsuleNavBar.axis` — `Axis.vertical` draws a rail.
- **Added:** `NavBarDestination.menuItems` (`NavBarMenuItem`) — a long-press menu.
- **Added:** `CapsuleNavBar.hapticFeedback` — selection click on a changed tap.
- **Performance:** tiles whose look is unchanged are no longer rebuilt when the
  selection moves.

## 1.5.1

- Licensed under BSD-3-Clause. Requires a newer Dart SDK and Flutter; dependencies upgraded. No change to the public API.

## 1.5.0

- **Added:** `NavBarDestination.enabled` — `false` dims the destination, ignores
  taps and the keyboard, never calls `onDestinationSelected` for it, and has
  screen readers announce it as disabled. Defaults to `true`.
- **Performance:** in the equal-width layout the icons no longer go through an
  animation widget (their size never changes there), and each tile's ink
  overlay resolves from a colour computed once per build.
- **Live demo:** the example is published to GitHub Pages on every merge to
  `main` — https://ctrlaltdevelop.github.io/capsule_nav_bar/

## 1.4.1

- **Added:** `activeItemWidth` — set it (say, `90`) and the selected destination
  takes that many logical pixels of the bar with every label kept, its icon and
  label grown by `expandedIconScale` (1.2) and `expandedLabelScale` (1.1), the
  rest sharing what is left. It also replaces `activeItemFlex` under
  `activeLabelOnly`. On the theme and per widget; null keeps equal widths.
- **Added:** `itemSpacing` — a gap between destinations (default 0, so nothing
  moves). The bar grows to hold it, and the indicator slides across it, in the
  equal layout and in the `activeItemWidth` / `activeLabelOnly` one alike.
- **Added:** `iconLabelSpacing` is now a `CapsuleNavBar` argument too, so the
  icon-to-label gap can be set on the widget as well as on the theme.

## 1.4.0

- **Added:** `activeLabelOnly` — only the selected destination shows its label,
  in a wider tab with a bigger label, while the others shrink to an icon, so
  long titles such as "Social Trade" fit. Every metric is customizable, on the
  theme and per widget: `activeIconScale`, `inactiveIconScale`,
  `activeLabelScale`, `activeLabelSpacing` and `activeItemFlex`.
- **Changed:** the example's "Trade" destination is now "Social Trade", to
  show the long-label case, and the README images and GIF are regenerated.

## 1.3.0

- **Fixed:** an unrelated rebuild of the host — a theme or `MediaQuery` change,
  say — while a navigation was still in flight snapped the highlight back to the
  old destination, then forward again. The bar now follows `activeIndex` only
  when the host *changes* it, as documented. A host that refuses a tap must
  therefore move `activeIndex` itself (or rebuild with a different value) to
  take the highlight back.
- **Fixed:** in a bounded slot such as `Scaffold.bottomNavigationBar` the bar
  stretched to the slot's full height and left the body none. It shrink-wraps
  its height now, as it already did inside a `Stack`.
- **Fixed:** a `barColor` set on the widget lost to a `barGradient` registered
  on the theme, so the override did nothing. It wins now.
- **Added:** the bar is a `tabBar` and each destination a `tab` to assistive
  tech, and each announces its position — "Tab 2 of 3", localized, as Material's
  own bar does. A host with no Material localizations gets no position rather
  than an error.
- **Added:** `CapsuleNavBarTheme.copyWith` can unset the nullable fields, with a
  `clear…` flag for each (`clearScrimColor`, `clearBarGradient`, …). Passing null
  still means "keep".
- **Added:** `NavBarDestination.showBadge` and `badgeLabel` — a dot, or a short
  text such as an unread count, on the destination's icon. The label is read
  out after the destination's own.

## 1.2.2

- No change to the published code. CI moved to the shared reusable workflow in
  CtrlAltDevelop/ci-workflows: formatting, `analyze --fatal-infos`, the tests,
  the example, a changelog entry per version, and a pana score with no points
  lost — the same gate across every package here.

## 1.2.1

- **Fixed:** a focused destination was announced as an ordinary button. The
  tile's semantics exclude its children, so the focus state the `InkWell`
  reports never reached a screen reader; the tile now carries `focusable` and
  `focused` itself.
- **Fixed:** an assistive tap went straight to `onDestinationSelected` and
  skipped the platform's tap feedback, which a pointer or the keyboard got.
  All three take the one path now.
- The bar depends on the bottom inset and the text scale specifically rather
  than on the whole `MediaQuery`, so it no longer rebuilds on every unrelated
  metric change — the keyboard coming up, say.
- Dependencies are given as explicit ranges (`material_ui: ">=1.0.0 <2.0.0"`)
  rather than carets, widening the floor to `material_ui` 1.0.0. The package
  analyses and its tests pass against that floor.

## 1.2.0

- **Fixed:** `barGradient` threw a `ShapeDecoration` assertion unless `glass`
  was also set — the plain bar passed both a colour and a gradient, which the
  decoration does not take together.
- Destinations are keyboard-operable: they take focus in the traversal order and
  answer Enter and Space, where before only a pointer could reach them. They
  gain hover, focus and pressed states, clipped to the pill's own shape, and
  they give the platform's tap feedback.
- The bar keeps clear of the bottom system inset — the home indicator, or a
  gesture bar — adding it under `margin` and stretching the scrim over it.
  `useSafeArea` turns it off, on the theme and per instance.
- The bar grows with the platform's text scale rather than ellipsizing its
  labels, capped at `maxHeightScale` times `height`.
- "Reduce motion" is honoured: the indicator snaps to the selection instead of
  sliding to it.
- `CapsuleNavBarTheme` compares by value and describes itself in the devtools,
  so a theme change no longer rebuilds on identity alone.
- `CapsuleNavBarTheme.lerpDouble` is private now; it was an internal helper
  shadowing `dart:ui`'s. **Breaking** only for code that called it directly.
- Tooling, none of which changes the widget: a CI workflow, goldens covering
  light, dark, RTL, a gradient fill and a large text scale, stricter analysis
  (`public_member_api_docs` and the strict language modes among them), and a
  `.pubignore` that keeps the README's GIF out of the archive — 213 KB now,
  from 284 KB.

## 1.1.0

- `glass` — an opt-in backdrop blur behind the bar, for the frosted look, with
  `glassBlur` for its sigma. Off by default, since a `BackdropFilter` is not
  free. On the theme and per instance, like every other knob.
- The blur is drawn inside the bar's own clip, so the frost stops at the
  capsule's edge, and the fill is painted *over* it — frosted glass is a
  translucent sheet laid on a blurred backdrop, where a fill painted underneath
  would be blurred along with the content and read as a smear. The border rides
  on that same layer, so it stays a hairline, while `barShadows` are painted
  outside the clip and are left alone by the blur.
- `barGradient` — the bar's fill as a gradient, for the diagonal sheen a glass
  surface catches. Wins over `barColor`.
- `CapsuleNavBar.glassKey`, on the backdrop filter, so a host can assert the
  frost is there.

## 1.0.0

- First release.
- `CapsuleNavBar` — a bottom navigation bar that floats over the content as a
  rounded capsule, its selection marked by a pill sliding between destinations.
  The bar sizes itself to its destinations and gives up width only when what it
  is offered cannot hold them.
- `NavBarDestination` — a label and the pair of icons drawn for it: the line
  icon while another destination is selected, the filled one while this is.
- A scrim that fades the ambient background up behind the bar, so content
  scrolling underneath does not collide with it. Off when no
  `CapsuleNavBarTheme.scrimColor` is set.
- Taps are highlighted before they are reported, so the bar stays responsive
  while the host switches a router branch. An out-of-range `activeIndex` — the
  `-1` a router reports between branches — leaves the highlight alone.
- `CapsuleNavBarTheme`, a `ThemeExtension` covering colours, text styles,
  shapes and metrics, with `copyWith` and `lerp`. With none registered, the
  palette is derived from the ambient `ColorScheme`.
- Corners are drawn by `RoundedSuperellipseBorder`, in the framework since
  Flutter 3.32, so the smoothed iOS-style squircle costs no extra dependency.
  `barShape` and `indicatorShape` take a whole `ShapeBorder`, on the theme or
  per instance, so a host can bring corner geometry this package does not ship
  — a `figma_squircle` squircle, for instance — and keep that dependency in its
  own pubspec.
- Right-to-left is handled by positioning the indicator with
  `AlignmentDirectional`.
- Destinations are exposed to screen readers as buttons carrying their selected
  state.
- README screenshots and the animated GIF are generated from the real widgets by
  `example/test/screenshots_test.dart` and `example/tool/record_nav_gif.dart`.
- Material comes from the `material_ui` package, not from
  `package:flutter/material.dart`. The types this package exposes —
  `ThemeExtension`, `ThemeData`, `ColorScheme`, `TextTheme` — are
  `material_ui`'s, and those are distinct from the framework's classes of the
  same name, so a host registering `CapsuleNavBarTheme` has to be on
  `material_ui` too.
