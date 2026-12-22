import 'dart:math' as math;
import 'dart:ui' show ImageFilter, SemanticsRole;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'capsule_nav_bar_theme.dart';
import 'nav_bar_destination.dart';

part 'destination_tile.dart';

/// The default duration of the indicator slide.
const Duration kCapsuleNavBarDuration = Duration(milliseconds: 300);

/// A bottom navigation bar that floats over the content as a rounded capsule,
/// its selection marked by a pill that slides between destinations.
///
/// The bar draws a destination's filled icon while it is selected and its line
/// icon otherwise, and fades a scrim up behind itself so content scrolling
/// underneath does not collide with it. Set [glass] and it frosts what passes
/// beneath it as well. Colours, shapes and metrics come from
/// [CapsuleNavBarTheme]; per-instance overrides on the widget win over it.
///
/// ```dart
/// CapsuleNavBar(
///   destinations: const [
///     NavBarDestination(
///       label: 'Home',
///       lineIcon: Icons.home_outlined,
///       fillIcon: Icons.home,
///     ),
///     NavBarDestination(
///       label: 'Search',
///       lineIcon: Icons.search_outlined,
///       fillIcon: Icons.search,
///     ),
///   ],
///   activeIndex: _index,
///   onDestinationSelected: (i) => setState(() => _index = i),
/// )
/// ```
///
/// Place it at the bottom of a [Stack] over the content — or as a
/// `Scaffold.bottomNavigationBar`, though it is built to overlap what it sits
/// above. It sizes itself to its destinations, so give it the full width to
/// centre itself in.
///
/// The bar highlights a tap immediately and reports it afterwards, so it stays
/// responsive when [onDestinationSelected] does something slow, such as
/// switching a router branch. It then follows [activeIndex] again whenever the
/// host changes it.
///
/// The indicator is aligned along the text direction, so the bar reads
/// correctly under [TextDirection.rtl] with no extra work.
class CapsuleNavBar extends StatefulWidget {
  /// Creates a capsule navigation bar over [destinations], highlighting
  /// [activeIndex] and reporting taps to [onDestinationSelected].
  const CapsuleNavBar({
    super.key,
    required this.destinations,
    required this.activeIndex,
    required this.onDestinationSelected,
    this.duration = kCapsuleNavBarDuration,
    this.curve = Curves.easeInOut,
    this.distanceScaledDuration = false,
    this.axis = Axis.horizontal,
    this.hapticFeedback = false,
    this.showLabels = true,
    this.iconBuilder,
    this.onSelectedDoubleTap,
    this.showScrim = true,
    this.activeLabelOnly,
    this.activeIconScale,
    this.inactiveIconScale,
    this.activeLabelScale,
    this.activeLabelSpacing,
    this.activeItemFlex,
    this.activeItemWidth,
    this.expandedIconScale,
    this.expandedLabelScale,
    this.glass,
    this.glassBlur,
    this.height,
    this.itemWidth,
    this.itemSpacing,
    this.iconLabelSpacing,
    this.margin,
    this.barPadding,
    this.barRadius,
    this.indicatorRadius,
    this.barShape,
    this.indicatorShape,
    this.labelStyle,
    this.selectedLabelStyle,
    this.barColor,
    this.barGradient,
    this.indicatorColor,
    this.selectedItemColor,
    this.unselectedItemColor,
    this.scrimColor,
    this.useSafeArea,
    this.semanticLabel,
    this.indicatorStyle,
    this.indicatorGradient,
    this.centerAction,
    this.dragToSelect = false,
    this.arrowKeyNavigation = false,
    this.hideOnScrollController,
    this.animateBadges = false,
    this.maxVisibleDestinations,
    this.moreDestination = const NavBarDestination(
      label: 'More',
      lineIcon: Icons.more_horiz,
    ),
  }) : assert(destinations.length > 0, 'destinations must not be empty'),
       assert(
         maxVisibleDestinations == null || maxVisibleDestinations >= 2,
         'maxVisibleDestinations must be at least 2',
       );

  /// The destinations, laid out in order across the bar. Must not be empty.
  final List<NavBarDestination> destinations;

  /// Index of the highlighted destination, into [destinations].
  ///
  /// A value outside the range — the `-1` a router reports while it is between
  /// branches — leaves the current highlight alone rather than clearing it.
  final int activeIndex;

  /// Called with the tapped index, after the bar has moved its indicator.
  ///
  /// The bar only tracks which destination is highlighted; this callback owns
  /// the navigation itself. It is called for the already-selected destination
  /// too, so a host can reset that branch to its root.
  final ValueChanged<int> onDestinationSelected;

  /// How long the indicator takes to slide.
  final Duration duration;

  /// The curve the indicator slides on.
  final Curve curve;

  /// Whether [duration] is per step: sliding across two destinations then takes
  /// twice as long as sliding across one, so the pill's speed stays constant.
  final bool distanceScaledDuration;

  /// [Axis.vertical] lays the bar out as a rail — destinations stacked top to
  /// bottom, the pill sliding down — for tablets and desktop. The uneven
  /// `activeLabelOnly` / `activeItemWidth` layouts apply to horizontal only.
  final Axis axis;

  /// Whether a tap that changes the selection gives a selection-click haptic.
  final bool hapticFeedback;

  /// Whether destinations draw their labels. `false` gives an icon-only bar;
  /// the label is still announced by screen readers and, unless
  /// [NavBarDestination.tooltip] says otherwise, shown as the long-press
  /// tooltip.
  final bool showLabels;

  /// Builds each destination's icon instead of the plain `Icon` drawn from
  /// [NavBarDestination.lineIcon] / [NavBarDestination.fillIcon]. The badge is
  /// still drawn over the result.
  final NavBarIconBuilder? iconBuilder;

  /// Called with the index when the already-selected destination is double
  /// tapped, e.g. to scroll its page back to the top.
  ///
  /// Only the selected destination listens, so a tap elsewhere is never
  /// delayed; on the selected one a single tap is held back by the platform's
  /// double-tap window (about 300 ms) while this is set, and not reported when
  /// it turns out to be the first half of a double tap.
  final ValueChanged<int>? onSelectedDoubleTap;

  /// Whether to fade a scrim up behind the bar. Needs
  /// [CapsuleNavBarTheme.scrimColor] to be set; without it nothing is drawn.
  final bool showScrim;

  /// Overrides [CapsuleNavBarTheme.activeLabelOnly] — whether only the
  /// selected destination shows its label, in a wider tab with a bigger label,
  /// the rest shrinking to an icon.
  final bool? activeLabelOnly;

  /// Overrides [CapsuleNavBarTheme.activeIconScale].
  final double? activeIconScale;

  /// Overrides [CapsuleNavBarTheme.inactiveIconScale].
  final double? inactiveIconScale;

  /// Overrides [CapsuleNavBarTheme.activeLabelScale].
  final double? activeLabelScale;

  /// Overrides [CapsuleNavBarTheme.activeLabelSpacing].
  final double? activeLabelSpacing;

  /// Overrides [CapsuleNavBarTheme.activeItemFlex].
  final double? activeItemFlex;

  /// Overrides [CapsuleNavBarTheme.activeItemWidth] — the selected
  /// destination's width in logical pixels, with every label kept.
  final double? activeItemWidth;

  /// Overrides [CapsuleNavBarTheme.expandedIconScale].
  final double? expandedIconScale;

  /// Overrides [CapsuleNavBarTheme.expandedLabelScale].
  final double? expandedLabelScale;

  /// Overrides [CapsuleNavBarTheme.glass] — whether the bar frosts the content
  /// behind it. Needs a translucent [barColor] to show through.
  final bool? glass;

  /// Overrides [CapsuleNavBarTheme.glassBlur].
  final double? glassBlur;

  /// Overrides [CapsuleNavBarTheme.height].
  final double? height;

  /// Overrides [CapsuleNavBarTheme.itemWidth].
  final double? itemWidth;

  /// Overrides [CapsuleNavBarTheme.itemSpacing] — the gap between
  /// destinations.
  final double? itemSpacing;

  /// Overrides [CapsuleNavBarTheme.iconLabelSpacing] — the gap between a
  /// destination's icon and its label.
  final double? iconLabelSpacing;

  /// Overrides [CapsuleNavBarTheme.margin].
  final EdgeInsetsGeometry? margin;

  /// Overrides [CapsuleNavBarTheme.barPadding].
  final EdgeInsetsGeometry? barPadding;

  /// Overrides [CapsuleNavBarTheme.barRadius]. Any [BorderRadiusGeometry]
  /// works, [BorderRadiusDirectional] included.
  final BorderRadiusGeometry? barRadius;

  /// Overrides [CapsuleNavBarTheme.indicatorRadius], on the same terms.
  final BorderRadiusGeometry? indicatorRadius;

  /// Overrides [CapsuleNavBarTheme.barShape], and with it [barRadius].
  ///
  /// Any [ShapeBorder] at all, which is how a host brings its own corner
  /// geometry — a `StadiumBorder`, or a squircle from a package such as
  /// `figma_squircle` — without this package depending on it.
  final ShapeBorder? barShape;

  /// Overrides [CapsuleNavBarTheme.indicatorShape], and with it
  /// [indicatorRadius]. Any [ShapeBorder], as for [barShape].
  final ShapeBorder? indicatorShape;

  /// Overrides [CapsuleNavBarTheme.labelStyle].
  final TextStyle? labelStyle;

  /// Overrides [CapsuleNavBarTheme.selectedLabelStyle].
  final TextStyle? selectedLabelStyle;

  /// Overrides [CapsuleNavBarTheme.barColor].
  final Color? barColor;

  /// Overrides [CapsuleNavBarTheme.barGradient], and with it [barColor].
  final Gradient? barGradient;

  /// Overrides [CapsuleNavBarTheme.indicatorColor].
  final Color? indicatorColor;

  /// Overrides [CapsuleNavBarTheme.selectedItemColor].
  final Color? selectedItemColor;

  /// Overrides [CapsuleNavBarTheme.unselectedItemColor].
  final Color? unselectedItemColor;

  /// Overrides [CapsuleNavBarTheme.scrimColor].
  final Color? scrimColor;

  /// Overrides [CapsuleNavBarTheme.useSafeArea] — whether the bar keeps clear
  /// of the system inset at the bottom of the screen.
  final bool? useSafeArea;

  /// Overrides [CapsuleNavBarTheme.indicatorStyle].
  final NavBarIndicatorStyle? indicatorStyle;

  /// Overrides [CapsuleNavBarTheme.indicatorGradient], and with it
  /// [indicatorColor].
  final Gradient? indicatorGradient;

  /// A button of the host's own, docked in a slot of its own in the middle of
  /// the destinations. It is not a destination: it takes no index and the
  /// indicator never stops on it. With one set, the bar drops its tab-bar
  /// semantics role, which admits tabs only.
  final Widget? centerAction;

  /// Whether dragging along the bar slides the indicator under the finger.
  /// [onDestinationSelected] is called once, when the finger lifts.
  final bool dragToSelect;

  /// Whether the arrow keys, Home and End select a neighbouring destination
  /// while one has focus: left and right on a bar, up and down on a rail.
  final bool arrowKeyNavigation;

  /// The controller of the page's scroll view. The bar slides out of the way
  /// while the user scrolls towards the end, and back when they scroll the
  /// other way or the selection changes. Ignored by a vertical rail.
  final ScrollController? hideOnScrollController;

  /// Whether a badge scales in as it appears and out as it goes, and a new
  /// count scales in over the old one.
  final bool animateBadges;

  /// The most slots the destinations may take. With more destinations than
  /// this, the last slot is [moreDestination], which opens a menu of the rest.
  /// Indices stay those of [destinations].
  final int? maxVisibleDestinations;

  /// How the overflow slot looks.
  final NavBarDestination moreDestination;

  /// Screen-reader label for the bar as a whole.
  final String? semanticLabel;

  /// Test hook: called with the index of each destination tile as it builds.
  @visibleForTesting
  static void Function(int index)? debugOnTileBuild;

  /// Key on the sliding indicator, so host tests can find and measure it.
  static const Key indicatorKey = Key('capsule_nav_bar.indicator');

  /// Key on the scrim behind the bar, for the same reason.
  static const Key scrimKey = Key('capsule_nav_bar.scrim');

  /// Key on the backdrop filter drawn when the bar is in its glass mode, so a
  /// host can assert the frost is (or is not) there.
  static const Key glassKey = Key('capsule_nav_bar.glass');

  /// Where the indicator sits along the bar's main axis, from `-1` (start) to
  /// `1` (end).
  static double indicatorAlignment(int index, int count) =>
      count < 2 ? 0 : -1 + 2 * index / (count - 1);

  @override
  State<CapsuleNavBar> createState() => _CapsuleNavBarState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(IntProperty('activeIndex', activeIndex))
      ..add(
        IterableProperty<String>(
          'destinations',
          destinations.map((d) => d.label),
        ),
      )
      ..add(
        DiagnosticsProperty<Duration>(
          'duration',
          duration,
          defaultValue: kCapsuleNavBarDuration,
        ),
      )
      ..add(
        DiagnosticsProperty<Curve>(
          'curve',
          curve,
          defaultValue: Curves.easeInOut,
        ),
      )
      ..add(FlagProperty('showScrim', value: showScrim, ifFalse: 'no scrim'))
      ..add(
        FlagProperty(
          'activeLabelOnly',
          value: activeLabelOnly ?? false,
          ifTrue: 'active label only',
        ),
      )
      ..add(FlagProperty('glass', value: glass ?? false, ifTrue: 'frosted'))
      ..add(
        FlagProperty(
          'useSafeArea',
          value: useSafeArea ?? true,
          ifFalse: 'ignores the safe area',
        ),
      )
      ..add(StringProperty('semanticLabel', semanticLabel, defaultValue: null));
  }
}

class _CapsuleNavBarState extends State<CapsuleNavBar> {
  late int _activeIndex = widget.activeIndex;
  int _steps = 1;

  // Tiles are handed back as the very same widget when nothing about them
  // changed, which Flutter takes as "no need to rebuild": a selection change
  // rebuilds the two tiles involved, not all of them.
  final _tiles = <int, _DestinationTile>{};

  bool _hidden = false;
  int? _dragFrom;
  final _focusNodes = <int, FocusNode>{};

  FocusNode _focusNode(int slot) =>
      _focusNodes.putIfAbsent(slot, FocusNode.new);

  @override
  void initState() {
    super.initState();
    widget.hideOnScrollController?.addListener(_onScroll);
  }

  @override
  void dispose() {
    widget.hideOnScrollController?.removeListener(_onScroll);
    for (final node in _focusNodes.values) {
      node.dispose();
    }
    super.dispose();
  }

  void _onScroll() {
    for (final position in widget.hideOnScrollController!.positions) {
      final direction = position.userScrollDirection;
      final atStart = position.pixels <= position.minScrollExtent;
      final hidden = atStart
          ? false
          : switch (direction) {
              ScrollDirection.reverse => true,
              ScrollDirection.forward => false,
              ScrollDirection.idle => _hidden,
            };
      if (hidden != _hidden) setState(() => _hidden = hidden);
    }
  }

  void _dragTo(int slot) {
    if (slot == _moreSlot || !widget.destinations[slot].enabled) return;
    _dragFrom ??= _activeIndex;
    if (slot == _activeIndex) return;
    if (widget.hapticFeedback) HapticFeedback.selectionClick();
    setState(() => _moveTo(slot));
  }

  void _endDrag() {
    final from = _dragFrom;
    _dragFrom = null;
    if (from != null && from != _activeIndex && _isValid(_activeIndex)) {
      widget.onDestinationSelected(_activeIndex);
    }
  }

  void _cancelDrag() {
    final from = _dragFrom;
    _dragFrom = null;
    if (from != null && _isValid(from)) setState(() => _moveTo(from));
  }

  KeyEventResult _onKey(KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final destinations = _visible(_activeIndex);
    final from = _focusNodes.entries
        .where((e) => e.key < destinations.length && e.value.hasFocus)
        .firstOrNull
        ?.key;
    if (from == null) return KeyEventResult.ignored;
    final vertical = widget.axis == Axis.vertical;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final back = vertical
        ? LogicalKeyboardKey.arrowUp
        : rtl
        ? LogicalKeyboardKey.arrowRight
        : LogicalKeyboardKey.arrowLeft;
    final forward = vertical
        ? LogicalKeyboardKey.arrowDown
        : rtl
        ? LogicalKeyboardKey.arrowLeft
        : LogicalKeyboardKey.arrowRight;
    final enabled = [
      for (var i = 0; i < destinations.length; i++)
        if (destinations[i].enabled) i,
    ];
    final at = enabled.indexOf(from);
    final key = event.logicalKey;
    final int to;
    if (key == LogicalKeyboardKey.home) {
      to = enabled.first;
    } else if (key == LogicalKeyboardKey.end) {
      to = enabled.last;
    } else if (key == back || key == forward) {
      to = enabled[(at + (key == back ? -1 : 1)) % enabled.length];
    } else {
      return KeyEventResult.ignored;
    }
    _focusNode(to).requestFocus();
    // The overflow slot takes focus, but is not a destination to select.
    if (to != _moreSlot) _handleTap(to);
    return KeyEventResult.handled;
  }

  _DestinationTile _cached(_DestinationTile fresh) {
    final old = _tiles[fresh.index];
    if (old != null && old.sameLook(fresh)) return old;
    return _tiles[fresh.index] = fresh;
  }

  /// The slot of the overflow menu, or null when every destination fits.
  int? get _moreSlot {
    final max = widget.maxVisibleDestinations;
    return max != null && widget.destinations.length > max ? max - 1 : null;
  }

  int _slotOf(int index) => math.min(index, _moreSlot ?? index);

  /// The destinations as drawn: the overflow ones folded into one.
  List<NavBarDestination> _visible(int activeIndex) {
    final more = _moreSlot;
    if (more == null) return widget.destinations;
    final hidden = widget.destinations.sublist(more);
    final base = widget.moreDestination;
    return [
      ...widget.destinations.take(more),
      NavBarDestination(
        label: base.label,
        lineIcon: base.lineIcon,
        fillIcon: base.fillIcon,
        semanticLabel: base.semanticLabel,
        tooltip: base.tooltip,
        showBadge: base.showBadge || hidden.any((d) => d.hasBadge),
        badgeLabel: base.badgeLabel,
        accentColor: activeIndex >= more
            ? widget.destinations[activeIndex].accentColor
            : base.accentColor,
        menuItems: [
          for (var i = more; i < widget.destinations.length; i++)
            NavBarMenuItem(
              label: widget.destinations[i].label,
              enabled: widget.destinations[i].enabled,
              onSelected: () => _handleTap(i),
            ),
        ],
      ),
    ];
  }

  void _moveTo(int index) {
    _steps = math.max(1, (_slotOf(index) - _slotOf(_activeIndex)).abs());
    _activeIndex = index;
    _hidden = false;
  }

  @override
  void didUpdateWidget(CapsuleNavBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.hideOnScrollController != oldWidget.hideOnScrollController) {
      oldWidget.hideOnScrollController?.removeListener(_onScroll);
      widget.hideOnScrollController?.addListener(_onScroll);
      _hidden = false;
    }
    // Only a change by the host moves the highlight: an unrelated rebuild
    // mid-navigation carries the old index and must not snap a tap back. An
    // out-of-range index — the `-1` reported while a router sits between
    // branches — is ignored, so the highlight never blinks off either.
    if (widget.activeIndex != oldWidget.activeIndex &&
        _isValid(widget.activeIndex) &&
        widget.activeIndex != _activeIndex) {
      setState(() => _moveTo(widget.activeIndex));
    } else if (!_isValid(_activeIndex) && _isValid(widget.activeIndex)) {
      // The destinations shrank past the highlight.
      _moveTo(widget.activeIndex);
    }
  }

  bool _isValid(int index) => index >= 0 && index < widget.destinations.length;

  /// Highlights the tap before reporting it, so the bar answers the touch even
  /// while the host is still switching route.
  void _handleTap(int index) {
    // A menu can outlive the destinations it listed.
    if (!mounted || !_isValid(index)) return;
    if (index != _activeIndex) {
      if (widget.hapticFeedback) HapticFeedback.selectionClick();
      setState(() => _moveTo(index));
    }
    widget.onDestinationSelected(index);
  }

  // Reads the callback at call time: a cached tile must not keep a stale one.
  void _handleDoubleTap(int index) => widget.onSelectedDoubleTap?.call(index);

  // One deep comparison per build here lets every tile compare by identity.
  CapsuleNavBarTheme? _lastTheme;

  /// The theme, with this widget's per-instance overrides applied.
  CapsuleNavBarTheme _theme(BuildContext context) =>
      CapsuleNavBarTheme.of(context).copyWith(
        activeLabelOnly: widget.activeLabelOnly,
        activeIconScale: widget.activeIconScale,
        inactiveIconScale: widget.inactiveIconScale,
        activeLabelScale: widget.activeLabelScale,
        activeLabelSpacing: widget.activeLabelSpacing,
        activeItemFlex: widget.activeItemFlex,
        activeItemWidth: widget.activeItemWidth,
        expandedIconScale: widget.expandedIconScale,
        expandedLabelScale: widget.expandedLabelScale,
        glass: widget.glass,
        glassBlur: widget.glassBlur,
        height: widget.height,
        itemWidth: widget.itemWidth,
        itemSpacing: widget.itemSpacing,
        iconLabelSpacing: widget.iconLabelSpacing,
        margin: widget.margin,
        barPadding: widget.barPadding,
        barRadius: widget.barRadius,
        indicatorRadius: widget.indicatorRadius,
        barShape: widget.barShape,
        indicatorShape: widget.indicatorShape,
        labelStyle: widget.labelStyle,
        selectedLabelStyle: widget.selectedLabelStyle,
        barColor: widget.barColor,
        barGradient: widget.barGradient,
        // The theme's gradient would otherwise win over a colour set here.
        clearBarGradient: widget.barColor != null && widget.barGradient == null,
        indicatorColor: widget.indicatorColor,
        selectedItemColor: widget.selectedItemColor,
        unselectedItemColor: widget.unselectedItemColor,
        scrimColor: widget.scrimColor,
        useSafeArea: widget.useSafeArea,
        indicatorStyle: widget.indicatorStyle,
        indicatorGradient: widget.indicatorGradient,
        // As for the bar: a colour set here beats the theme's gradient.
        clearIndicatorGradient:
            widget.indicatorColor != null && widget.indicatorGradient == null,
      );

  @override
  Widget build(BuildContext context) {
    final fresh = _theme(context);
    final theme = fresh == _lastTheme ? _lastTheme! : (_lastTheme = fresh);
    final direction = Directionality.of(context);
    final barPadding = theme.barPadding.resolve(direction);
    final scrimColor = theme.scrimColor;
    final activeIndex = _isValid(_activeIndex) ? _activeIndex : 0;
    final vertical = widget.axis == Axis.vertical;
    final duration = widget.distanceScaledDuration
        ? widget.duration * _steps
        : widget.duration;

    // The home indicator (or gesture bar) is added under the bar rather than
    // eaten out of its margin, so the bar floats the full margin above it.
    // Read through the targeted accessors, so the bar rebuilds when the inset
    // or the text scale changes and not on every unrelated MediaQuery change —
    // the keyboard coming up, say.
    final safeInset = theme.useSafeArea
        ? MediaQuery.viewPaddingOf(context).bottom
        : 0.0;
    final margin =
        theme.margin.resolve(direction) + EdgeInsets.only(bottom: safeInset);
    // Labels grow with the text scale, so the bar grows with them.
    final height = theme.heightFor(MediaQuery.textScalerOf(context));

    Widget bar = Semantics(
      // A tab bar may hold tabs only, which a centre action is not.
      role: widget.centerAction == null
          ? SemanticsRole.tabBar
          : SemanticsRole.none,
      label: widget.semanticLabel,
      container: true,
      explicitChildNodes: true,
      child: LayoutBuilder(
        builder: (context, constraints) {
          // The bar sizes itself to its destinations, and gives up width only
          // when what it is offered cannot hold them.
          final destinations = _visible(activeIndex);
          final count =
              destinations.length + (widget.centerAction == null ? 0 : 1);
          final itemExtent = height - barPadding.vertical;
          final wanted = vertical
              ? theme.itemWidth + barPadding.horizontal
              : count * theme.itemWidth +
                    (count - 1) * theme.itemSpacing +
                    barPadding.horizontal;
          final barHeight = vertical
              ? count * itemExtent +
                    (count - 1) * theme.itemSpacing +
                    barPadding.vertical
              : height;
          final available = constraints.hasBoundedWidth
              ? math.max(0.0, constraints.maxWidth - margin.horizontal)
              : wanted;

          return Stack(
            children: [
              if (widget.showScrim && scrimColor != null)
                _Scrim(
                  color: scrimColor,
                  height: theme.scrimHeight + safeInset,
                ),
              Padding(
                padding: margin,
                // heightFactor shrink-wraps the bar, so a bounded slot such as
                // Scaffold.bottomNavigationBar is not filled top to bottom.
                child: Align(
                  heightFactor: 1,
                  child: _Bar(
                    theme: theme,
                    destinations: destinations,
                    activeIndex: _slotOf(activeIndex),
                    moreSlot: _moreSlot,
                    animateBadges: widget.animateBadges,
                    focusNodeOf: widget.arrowKeyNavigation ? _focusNode : null,
                    onDrag: widget.dragToSelect ? _dragTo : null,
                    onDragEnd: _endDrag,
                    onDragCancel: _cancelDrag,
                    centerAction: widget.centerAction,
                    activeLabelOnly: theme.activeLabelOnly,
                    vertical: vertical,
                    showLabels: widget.showLabels,
                    iconBuilder: widget.iconBuilder,
                    itemExtent: itemExtent,
                    expanded:
                        !vertical &&
                        (theme.activeLabelOnly ||
                            theme.activeItemWidth != null),
                    onTap: _handleTap,
                    onDoubleTap: widget.onSelectedDoubleTap == null
                        ? null
                        : _handleDoubleTap,
                    cache: _cached,
                    duration: duration,
                    curve: widget.curve,
                    width: math.min(wanted, available),
                    height: barHeight,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );

    if (widget.arrowKeyNavigation) {
      bar = Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onKeyEvent: (_, event) => _onKey(event),
        child: bar,
      );
    }
    if (widget.hideOnScrollController != null && !vertical) {
      bar = ExcludeFocus(
        excluding: _hidden,
        child: ExcludeSemantics(
          excluding: _hidden,
          child: IgnorePointer(
            ignoring: _hidden,
            child: AnimatedSlide(
              offset: _hidden ? const Offset(0, 1) : Offset.zero,
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : widget.duration,
              curve: widget.curve,
              child: bar,
            ),
          ),
        ),
      );
    }
    return bar;
  }
}

/// The gradient that fades content out from under the bar.
class _Scrim extends StatelessWidget {
  const _Scrim({required this.color, required this.height});

  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      key: CapsuleNavBar.scrimKey,
      left: 0,
      right: 0,
      bottom: 0,
      height: height,
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [color.withValues(alpha: 0), color],
            ),
          ),
        ),
      ),
    );
  }
}

/// The floating capsule: the indicator, and the destinations over it.
class _Bar extends StatelessWidget {
  const _Bar({
    required this.theme,
    required this.destinations,
    required this.activeIndex,
    required this.moreSlot,
    required this.centerAction,
    required this.animateBadges,
    required this.focusNodeOf,
    required this.onDrag,
    required this.onDragEnd,
    required this.onDragCancel,
    required this.activeLabelOnly,
    required this.expanded,
    required this.vertical,
    required this.showLabels,
    required this.iconBuilder,
    required this.itemExtent,
    required this.onTap,
    required this.onDoubleTap,
    required this.cache,
    required this.duration,
    required this.curve,
    required this.width,
    required this.height,
  });

  final CapsuleNavBarTheme theme;
  final List<NavBarDestination> destinations;
  final int activeIndex;
  final int? moreSlot;
  final Widget? centerAction;
  final bool animateBadges;
  final FocusNode Function(int)? focusNodeOf;

  /// Set when the bar can be dragged along, with the slot under the finger.
  final ValueChanged<int>? onDrag;
  final VoidCallback onDragEnd;
  final VoidCallback onDragCancel;
  final bool activeLabelOnly;
  final bool expanded;
  final bool vertical;
  final bool showLabels;
  final NavBarIconBuilder? iconBuilder;
  final double itemExtent;
  final ValueChanged<int> onTap;
  final ValueChanged<int>? onDoubleTap;
  final _DestinationTile Function(_DestinationTile) cache;
  final Duration duration;
  final Curve curve;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final accent = destinations[activeIndex].accentColor;

    final content = Padding(
      padding: theme.barPadding,
      child: LayoutBuilder(
        builder: (context, constraints) {
          _DestinationTile tile(int i) => cache(
            _DestinationTile(
              destination: destinations[i],
              index: i,
              count: destinations.length,
              theme: theme,
              textTheme: textTheme,
              selected: i == activeIndex,
              activeLabelOnly: activeLabelOnly,
              expanded: expanded,
              showLabels: showLabels,
              iconBuilder: iconBuilder,
              duration: duration,
              curve: curve,
              opensMenuOnTap: i == moreSlot,
              focusNode: focusNodeOf?.call(i),
              animateBadges: animateBadges,
              onTap: () => onTap(i),
              onDoubleTap:
                  i == activeIndex && i != moreSlot && onDoubleTap != null
                  ? () => onDoubleTap!(i)
                  : null,
            ),
          );

          // Reports the last destination starting before the finger.
          Widget draggable(double Function(int) startOf, Widget child) {
            final drag = onDrag;
            if (drag == null) return child;
            void update(Offset at) {
              final main = vertical
                  ? at.dy
                  : Directionality.of(context) == TextDirection.rtl
                  ? constraints.maxWidth - at.dx
                  : at.dx;
              var hit = 0;
              for (var i = 1; i < destinations.length; i++) {
                if (startOf(i) <= main) hit = i;
              }
              drag(hit);
            }

            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              excludeFromSemantics: true,
              onHorizontalDragUpdate: vertical
                  ? null
                  : (d) => update(d.localPosition),
              onHorizontalDragEnd: vertical ? null : (_) => onDragEnd(),
              onHorizontalDragCancel: vertical ? null : onDragCancel,
              onVerticalDragUpdate: vertical
                  ? (d) => update(d.localPosition)
                  : null,
              onVerticalDragEnd: vertical ? (_) => onDragEnd() : null,
              onVerticalDragCancel: vertical ? onDragCancel : null,
              child: child,
            );
          }

          // The selected destination takes more of the bar than the rest — a
          // fixed width, or a number of shares — so its label has room:
          // "Social Trade" would not fit a plain equal share. Everything slides
          // together.
          // The centre action takes a slot of its own, which the destinations
          // and the indicator step over.
          final action = centerAction == null
              ? null
              : Center(child: centerAction);
          final split = destinations.length ~/ 2;
          int slotOf(int i) => action != null && i >= split ? i + 1 : i;
          final count = destinations.length + (action == null ? 0 : 1);
          final activeSlot = slotOf(activeIndex);
          // Gaps that would leave the destinations no room are dropped.
          final gap =
              !vertical &&
                  (count - 1) * theme.itemSpacing >= constraints.maxWidth
              ? 0.0
              : theme.itemSpacing;
          if (expanded) {
            // What the gaps leave to share out between the destinations.
            final inner = math.max(
              0.0,
              constraints.maxWidth - (count - 1) * gap,
            );
            final active = count == 1
                ? inner
                : (theme.activeItemWidth ??
                          theme.activeItemFlex *
                              inner /
                              (count - 1 + theme.activeItemFlex))
                      .clamp(0.0, inner);
            final unit = count == 1 ? 0.0 : (inner - active) / (count - 1);
            final snap = MediaQuery.disableAnimationsOf(context);
            Widget slot({
              required double start,
              required double width,
              required Widget child,
              Key? key,
            }) => AnimatedPositionedDirectional(
              key: key,
              duration: snap ? Duration.zero : duration,
              curve: curve,
              start: start,
              width: width,
              top: 0,
              bottom: 0,
              child: child,
            );
            double startOf(int slot) => slot <= activeSlot
                ? slot * (unit + gap)
                : (slot - 1) * (unit + gap) + active + gap;
            return draggable(
              (i) => startOf(slotOf(i)),
              Stack(
                children: [
                  slot(
                    key: CapsuleNavBar.indicatorKey,
                    start: activeSlot * (unit + gap),
                    width: active,
                    child: RepaintBoundary(
                      child: _IndicatorFill(theme: theme, accent: accent),
                    ),
                  ),
                  for (var i = 0; i < destinations.length; i++)
                    slot(
                      start: startOf(slotOf(i)),
                      width: i == activeIndex ? active : unit,
                      child: tile(i),
                    ),
                  if (action != null)
                    slot(start: startOf(split), width: unit, child: action),
                ],
              ),
            );
          }

          final itemWidth = vertical
              ? constraints.maxWidth
              : (constraints.maxWidth - (count - 1) * gap) / count;
          final extent = (vertical ? itemExtent : itemWidth) + gap;
          return draggable(
            (i) => slotOf(i) * extent,
            Stack(
              children: [
                _Indicator(
                  theme: theme,
                  accent: accent,
                  duration: duration,
                  curve: curve,
                  width: itemWidth,
                  height: vertical ? itemExtent : null,
                  alignment: CapsuleNavBar.indicatorAlignment(
                    activeSlot,
                    count,
                  ),
                ),
                Flex(
                  direction: vertical ? Axis.vertical : Axis.horizontal,
                  spacing: gap,
                  children: [
                    for (var i = 0; i < destinations.length; i++) ...[
                      if (action != null && i == split) Expanded(child: action),
                      Expanded(child: tile(i)),
                    ],
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );

    // Without the frost the bar is one decorated, clipped box.
    if (!theme.glass) {
      return Container(
        width: width,
        height: height,
        clipBehavior: Clip.antiAlias,
        decoration: ShapeDecoration(
          // ShapeDecoration takes one fill or the other, never both.
          color: theme.barGradient == null ? theme.barColor : null,
          gradient: theme.barGradient,
          shape: theme.resolvedBarShape,
          shadows: theme.barShadows,
        ),
        child: content,
      );
    }

    final shape = theme.resolvedBarShape;

    return Container(
      width: width,
      height: height,
      // Clip and shadows only. The shadows fall outside the clip, so the blur
      // below cannot smear them, and the fill is deliberately not painted here
      // — see below. The border comes off this copy for the same reason: it is
      // drawn crisply over the frost instead of through it.
      clipBehavior: Clip.antiAlias,
      decoration: ShapeDecoration(
        shape: shape is OutlinedBorder
            ? shape.copyWith(side: BorderSide.none)
            : shape,
        shadows: theme.barShadows,
      ),
      child: BackdropFilter(
        key: CapsuleNavBar.glassKey,
        filter: ImageFilter.blur(
          sigmaX: theme.glassBlur,
          sigmaY: theme.glassBlur,
        ),
        // The fill sits *over* the blur, not under it: frosted glass is a
        // translucent sheet laid on a blurred backdrop. Painting it first
        // would instead blur the fill along with the content and read as a
        // smear. The border rides on the same layer, so it stays a hairline.
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: theme.barGradient == null ? theme.barColor : null,
            gradient: theme.barGradient,
            shape: shape,
          ),
          child: content,
        ),
      ),
    );
  }
}

/// The pill that slides behind the selected destination.
class _Indicator extends StatelessWidget {
  const _Indicator({
    required this.theme,
    required this.accent,
    required this.duration,
    required this.curve,
    required this.width,
    required this.alignment,
    this.height,
  });

  final CapsuleNavBarTheme theme;
  final Color? accent;
  final Duration duration;
  final Curve curve;
  final double width;
  final double alignment;

  /// Set in rail mode, where the pill slides along the vertical axis.
  final double? height;

  @override
  Widget build(BuildContext context) {
    // "Reduce motion" is honoured by snapping the pill into place rather than
    // sliding it; the selection still reads, it just does not travel.
    final animate = !MediaQuery.disableAnimationsOf(context);

    return Positioned.fill(
      child: RepaintBoundary(
        child: AnimatedAlign(
          duration: animate ? duration : Duration.zero,
          curve: curve,
          alignment: height == null
              ? AlignmentDirectional(alignment, 0)
              : Alignment(0, alignment),
          child: SizedBox(
            key: CapsuleNavBar.indicatorKey,
            width: width,
            height: height ?? double.infinity,
            child: _IndicatorFill(theme: theme, accent: accent),
          ),
        ),
      ),
    );
  }
}

/// What the indicator draws inside its slot, per [NavBarIndicatorStyle].
class _IndicatorFill extends StatelessWidget {
  const _IndicatorFill({required this.theme, required this.accent});

  static const double _underlineHeight = 3;
  static const double _underlineWidthFactor = 0.4;
  static const double _dotSize = 5;

  final CapsuleNavBarTheme theme;

  /// The selected destination's accent, which colours an underline or a dot.
  /// A pill keeps the theme's fill, as the accent colours what sits on it.
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final style = theme.indicatorStyle;
    final pill = style == NavBarIndicatorStyle.pill;
    final color = pill ? theme.indicatorColor : accent ?? theme.indicatorColor;
    final fill = DecoratedBox(
      decoration: ShapeDecoration(
        color: theme.indicatorGradient == null ? color : null,
        gradient: theme.indicatorGradient,
        shadows: theme.indicatorShadows,
        shape: switch (style) {
          NavBarIndicatorStyle.pill => theme.resolvedIndicatorShape,
          NavBarIndicatorStyle.underline => const StadiumBorder(),
          NavBarIndicatorStyle.dot => const CircleBorder(),
        },
      ),
    );
    return switch (style) {
      NavBarIndicatorStyle.pill => fill,
      NavBarIndicatorStyle.underline => Align(
        alignment: Alignment.bottomCenter,
        child: FractionallySizedBox(
          widthFactor: _underlineWidthFactor,
          child: SizedBox(height: _underlineHeight, child: fill),
        ),
      ),
      NavBarIndicatorStyle.dot => Align(
        alignment: Alignment.bottomCenter,
        child: SizedBox.square(dimension: _dotSize, child: fill),
      ),
    };
  }
}
