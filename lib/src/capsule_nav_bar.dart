import 'dart:async' show unawaited;
import 'dart:math' as math;
import 'dart:ui' show ImageFilter, SemanticsRole;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'capsule_nav_bar_theme.dart';
import 'nav_bar_destination.dart';

part 'bar_surface.dart';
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
    this.onDestinationLongPress,
    this.canSelect,
    this.visible = true,
    this.hideWhenKeyboardVisible = false,
    this.expandWidth = false,
    this.alignment = Alignment.center,
    this.leading,
    this.trailing,
    this.indicatorBuilder,
    this.labelBuilder,
    this.reselectScrollController,
    this.hideBadgeWhenSelected = false,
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

  /// Called with the index on a long press of a destination that has no
  /// [NavBarDestination.menuItems]. While set, those destinations show no
  /// long-press tooltip.
  final ValueChanged<int>? onDestinationLongPress;

  /// Asked before the selection moves to another destination; returning `false`
  /// leaves the highlight where it is and [onDestinationSelected] uncalled —
  /// for a page behind a sign-in, say. Covers taps, keys, the overflow menu and
  /// the end of a drag (the pill follows the finger, then snaps back). Changes
  /// of [activeIndex] by the host are not asked about.
  final bool Function(int index)? canSelect;

  /// `false` slides the bar out of the way, and takes it out of pointer,
  /// keyboard and screen-reader reach. A rail leaves towards the start side.
  /// The bar keeps its place in the layout, so float it over the content rather
  /// than using [Scaffold.bottomNavigationBar] if the room should be freed.
  final bool visible;

  /// Whether the bar slides out of the way while the on-screen keyboard is up.
  /// Read from the window itself, so it also works inside a [Scaffold] body,
  /// which hides the keyboard inset from `MediaQuery`.
  final bool hideWhenKeyboardVisible;

  /// Whether a horizontal bar fills the width it is given (less [margin] and
  /// any [leading] or [trailing]) instead of sizing to [itemWidth].
  final bool expandWidth;

  /// Where the bar sits across the width it is given, e.g.
  /// [AlignmentDirectional.centerEnd] on a tablet. Only the horizontal part
  /// matters, as the bar shrink-wraps its height.
  final AlignmentGeometry alignment;

  /// A widget floating beside the capsule, before it: towards the start of a
  /// bar, above a rail. A search button, say. With one set the bar drops its
  /// tab-bar semantics role, which admits tabs only.
  final Widget? leading;

  /// As [leading], after the capsule: towards the end of a bar, below a rail.
  final Widget? trailing;

  /// Draws the indicator in place of the pill, underline or dot. It is given
  /// the selected destination's slot to fill, and is hidden from screen
  /// readers.
  final NavBarIndicatorBuilder? indicatorBuilder;

  /// Builds each destination's label in place of the plain one-line `Text`.
  final NavBarLabelBuilder? labelBuilder;

  /// The scroll controller of a destination's page. Tapping the selected
  /// destination again scrolls that page back to its start, before
  /// [onDestinationSelected] is called.
  final ScrollController? Function(int index)? reselectScrollController;

  /// Whether the selected destination's badge is hidden, as something already
  /// seen.
  final bool hideBadgeWhenSelected;

  /// The gap between the capsule and [leading] or [trailing].
  static const double _accessorySpacing = 8;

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
      ..add(StringProperty('semanticLabel', semanticLabel, defaultValue: null))
      ..add(FlagProperty('visible', value: visible, ifFalse: 'hidden'))
      ..add(
        FlagProperty('expandWidth', value: expandWidth, ifTrue: 'full width'),
      )
      ..add(
        DiagnosticsProperty<AlignmentGeometry>(
          'alignment',
          alignment,
          defaultValue: Alignment.center,
        ),
      );
  }
}

class _CapsuleNavBarState extends State<CapsuleNavBar>
    with WidgetsBindingObserver {
  late int _activeIndex = widget.activeIndex;
  int _steps = 1;

  // Tiles are handed back as the very same widget when nothing about them
  // changed, which Flutter takes as "no need to rebuild": a selection change
  // rebuilds the two tiles involved, not all of them.
  final _tiles = <int, _DestinationTile>{};

  // Notifiers rather than setState: hiding the bar rebuilds none of it.
  final _scrolledAway = ValueNotifier<bool>(false);
  final _keyboardOpen = ValueNotifier<bool>(false);

  // Stable closures, so the overflow destination compares equal between builds
  // and its tile can be cached.
  final _menuTaps = <int, VoidCallback>{};

  VoidCallback _menuTap(int index) => _menuTaps.putIfAbsent(
    index,
    () =>
        () => _handleTap(index),
  );
  int? _dragFrom;
  final _focusNodes = <int, FocusNode>{};

  FocusNode _focusNode(int slot) =>
      _focusNodes.putIfAbsent(slot, FocusNode.new);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.hideOnScrollController?.addListener(_onScroll);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    didChangeMetrics();
  }

  @override
  void didChangeMetrics() {
    _keyboardOpen.value = View.of(context).viewInsets.bottom > 0;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.hideOnScrollController?.removeListener(_onScroll);
    _scrolledAway.dispose();
    _keyboardOpen.dispose();
    for (final node in _focusNodes.values) {
      node.dispose();
    }
    super.dispose();
  }

  void _onScroll() {
    for (final position in widget.hideOnScrollController!.positions) {
      final direction = position.userScrollDirection;
      final atStart = position.pixels <= position.minScrollExtent;
      _scrolledAway.value = atStart
          ? false
          : switch (direction) {
              ScrollDirection.reverse => true,
              ScrollDirection.forward => false,
              ScrollDirection.idle => _scrolledAway.value,
            };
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
    if (from == null || from == _activeIndex || !_isValid(_activeIndex)) return;
    if (!(widget.canSelect?.call(_activeIndex) ?? true)) {
      // `from` is out of range when the host's index was; that is drawn on the
      // first destination, so slide there and keep the old value.
      setState(() {
        _moveTo(_isValid(from) ? from : 0);
        _activeIndex = from;
      });
      return;
    }
    widget.onDestinationSelected(_activeIndex);
  }

  void _cancelDrag() {
    final from = _dragFrom;
    _dragFrom = null;
    if (from != null && _isValid(from)) setState(() => _moveTo(from));
  }

  KeyEventResult _onKey(KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    // Alt+Left is the browser's Back, and the like: not ours to take.
    final keys = HardwareKeyboard.instance;
    if (keys.isAltPressed || keys.isControlPressed || keys.isMetaPressed) {
      return KeyEventResult.ignored;
    }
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
    final unseen = [
      for (var i = more; i < widget.destinations.length; i++)
        if (!(widget.hideBadgeWhenSelected && i == activeIndex))
          widget.destinations[i],
    ];
    final base = widget.moreDestination;
    return [
      ...widget.destinations.take(more),
      NavBarDestination(
        label: base.label,
        lineIcon: base.lineIcon,
        fillIcon: base.fillIcon,
        semanticLabel: base.semanticLabel,
        tooltip: base.tooltip,
        enabled: base.enabled,
        showBadge: base.showBadge || unseen.any((d) => d.hasBadge),
        badgeLabel: base.badgeLabel,
        // A count of zero must not hide the hidden destinations' dot.
        badgeCount: (base.badgeCount ?? 0) > 0 ? base.badgeCount : null,
        badgeMaxCount: base.badgeMaxCount,
        badgeColor: base.badgeColor,
        badgeSemanticLabel: base.badgeSemanticLabel,
        accentColor: activeIndex >= more && _isValid(activeIndex)
            ? widget.destinations[activeIndex].accentColor
            : base.accentColor,
        menuItems: [
          for (var i = more; i < widget.destinations.length; i++)
            NavBarMenuItem(
              label: widget.destinations[i].label,
              enabled: widget.destinations[i].enabled,
              onSelected: _menuTap(i),
            ),
        ],
      ),
    ];
  }

  void _moveTo(int index) {
    // An out-of-range highlight is drawn on the first destination.
    final from = _isValid(_activeIndex) ? _activeIndex : 0;
    _steps = math.max(1, (_slotOf(index) - _slotOf(from)).abs());
    _activeIndex = index;
    _scrolledAway.value = false;
  }

  @override
  void didUpdateWidget(CapsuleNavBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.hideOnScrollController != oldWidget.hideOnScrollController) {
      oldWidget.hideOnScrollController?.removeListener(_onScroll);
      widget.hideOnScrollController?.addListener(_onScroll);
      _scrolledAway.value = false;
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
      if (!(widget.canSelect?.call(index) ?? true)) return;
      if (widget.hapticFeedback) HapticFeedback.selectionClick();
      setState(() => _moveTo(index));
    } else {
      _scrollToStart(index);
    }
    widget.onDestinationSelected(index);
  }

  void _scrollToStart(int index) {
    final controller = widget.reselectScrollController?.call(index);
    if (controller == null) return;
    final animate =
        !MediaQuery.disableAnimationsOf(context) &&
        widget.duration > Duration.zero;
    for (final position in controller.positions.toList()) {
      if (animate) {
        unawaited(
          position.animateTo(
            position.minScrollExtent,
            duration: widget.duration,
            curve: widget.curve,
          ),
        );
      } else {
        position.jumpTo(position.minScrollExtent);
      }
    }
  }

  // Reads the callback at call time: a cached tile must not keep a stale one.
  void _handleDoubleTap(int index) => widget.onSelectedDoubleTap?.call(index);

  void _handleLongPress(int index) {
    if (_isValid(index)) widget.onDestinationLongPress?.call(index);
  }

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
      role:
          widget.centerAction == null &&
              widget.leading == null &&
              widget.trailing == null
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
          final sized = vertical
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
              : sized;
          final wanted =
              widget.expandWidth && !vertical && constraints.hasBoundedWidth
              ? available
              : sized;

          final capsule = _Bar(
            theme: theme,
            destinations: destinations,
            activeIndex: _slotOf(activeIndex),
            selectedIndex: activeIndex,
            moreSlot: _moreSlot,
            animateBadges: widget.animateBadges,
            hideBadgeWhenSelected: widget.hideBadgeWhenSelected,
            focusNodeOf: widget.arrowKeyNavigation ? _focusNode : null,
            onDrag: widget.dragToSelect ? _dragTo : null,
            onDragEnd: _endDrag,
            onDragCancel: _cancelDrag,
            centerAction: widget.centerAction,
            activeLabelOnly: theme.activeLabelOnly,
            vertical: vertical,
            showLabels: widget.showLabels,
            iconBuilder: widget.iconBuilder,
            labelBuilder: widget.labelBuilder,
            indicatorBuilder: widget.indicatorBuilder,
            itemExtent: itemExtent,
            expanded:
                !vertical &&
                (theme.activeLabelOnly || theme.activeItemWidth != null),
            onTap: _handleTap,
            onDoubleTap: widget.onSelectedDoubleTap == null
                ? null
                : _handleDoubleTap,
            onLongPress: widget.onDestinationLongPress == null
                ? null
                : _handleLongPress,
            cache: _cached,
            duration: duration,
            curve: widget.curve,
            width: math.min(wanted, available),
            height: barHeight,
          );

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
                  alignment: widget.alignment,
                  child: _withAccessories(
                    capsule,
                    axis: widget.axis,
                    bounded: vertical
                        ? constraints.hasBoundedHeight
                        : constraints.hasBoundedWidth,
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
    return _hideable(bar, vertical: vertical, direction: direction);
  }

  Widget _withAccessories(
    Widget capsule, {
    required Axis axis,
    required bool bounded,
  }) {
    final leading = widget.leading;
    final trailing = widget.trailing;
    // Always a Flex with a keyed capsule, so that a host showing an accessory
    // on some pages only keeps the capsule's state and its sliding indicator.
    const key = ValueKey('capsule_nav_bar.capsule');
    return Flex(
      direction: axis,
      mainAxisSize: MainAxisSize.min,
      spacing: CapsuleNavBar._accessorySpacing,
      children: [
        ?leading,
        // The capsule gives way to the accessories when space is short.
        if (bounded)
          Flexible(key: key, child: capsule)
        else
          KeyedSubtree(key: key, child: capsule),
        ?trailing,
      ],
    );
  }

  /// Slides [bar] away while anything asks for it. Always in the tree, so that
  /// turning an option on or off keeps the bar's state and animates.
  Widget _hideable(
    Widget bar, {
    required bool vertical,
    required TextDirection direction,
  }) {
    final away = !vertical
        ? const Offset(0, 1)
        : Offset(direction == TextDirection.ltr ? -1 : 1, 0);
    final slide = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : widget.duration;
    return ListenableBuilder(
      listenable: Listenable.merge([_scrolledAway, _keyboardOpen]),
      child: bar,
      builder: (context, child) {
        final hidden =
            !widget.visible ||
            (widget.hideWhenKeyboardVisible && _keyboardOpen.value) ||
            (!vertical &&
                widget.hideOnScrollController != null &&
                _scrolledAway.value);
        return ExcludeFocus(
          excluding: hidden,
          child: ExcludeSemantics(
            excluding: hidden,
            child: IgnorePointer(
              ignoring: hidden,
              child: AnimatedSlide(
                offset: hidden ? away : Offset.zero,
                duration: slide,
                curve: widget.curve,
                child: child,
              ),
            ),
          ),
        );
      },
    );
  }
}
