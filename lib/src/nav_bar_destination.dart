import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// One destination of a [CapsuleNavBar].
///
/// A destination is a [label] and the pair of icons drawn for it: [lineIcon]
/// while another destination is selected, [fillIcon] while this one is.
/// Material's outlined and filled variants pair up directly, and so does any
/// other family shipping two weights, which gives the bar its
/// filled-on-select look for free:
///
/// ```dart
/// const NavBarDestination(
///   label: 'Home',
///   lineIcon: Icons.home_outlined,
///   fillIcon: Icons.home,
/// )
/// ```
///
/// With only one weight to hand, pass it as both.
@immutable
class NavBarDestination {
  /// Creates a destination labelled [label], drawn as [lineIcon] unselected
  /// and [fillIcon] — [lineIcon] again when it is left out — selected.
  const NavBarDestination({
    required this.label,
    required this.lineIcon,
    IconData? fillIcon,
    this.semanticLabel,
    this.tooltip,
    this.showBadge = false,
    this.badgeLabel,
    this.enabled = true,
    this.badgeCount,
    this.badgeMaxCount = 99,
    this.menuItems = const [],
    this.accentColor,
  }) : fillIcon = fillIcon ?? lineIcon;

  /// The text shown under the icon.
  final String label;

  /// The icon drawn while the destination is *not* selected.
  final IconData lineIcon;

  /// The icon drawn while the destination is selected. Defaults to [lineIcon].
  final IconData fillIcon;

  /// Screen-reader label. Falls back to [label].
  final String? semanticLabel;

  /// Long-press tooltip. No tooltip is shown when null.
  final String? tooltip;

  /// Whether a badge sits on the icon — a bare dot, or [badgeLabel] in it.
  final bool showBadge;

  /// Text of the badge, such as an unread count. A dot is drawn when null.
  /// Only shown while [showBadge] is set, and read out after the label.
  final String? badgeLabel;

  /// Whether the destination can be tapped. A disabled one is dimmed, ignores
  /// taps and the keyboard, and is announced as disabled; the bar never calls
  /// `onDestinationSelected` for it.
  final bool enabled;

  /// A numeric badge: shown while above zero, as `99+` past [badgeMaxCount].
  /// When set it wins over [showBadge] and [badgeLabel].
  final int? badgeCount;

  /// The largest count shown in full by [badgeCount].
  final int badgeMaxCount;

  /// Entries of the menu opened by long-pressing the destination. No menu
  /// (and no [tooltip] suppression) when empty.
  final List<NavBarMenuItem> menuItems;

  /// The colour of this destination while selected, in place of the theme's
  /// `selectedItemColor`. It also colours an underline or dot indicator.
  final Color? accentColor;

  /// Whether any badge is drawn.
  bool get hasBadge => badgeCount != null ? badgeCount! > 0 : showBadge;

  /// The badge text, or null for a bare dot (or no badge).
  String? get effectiveBadgeLabel {
    final count = badgeCount;
    if (count == null) return badgeLabel;
    return count > badgeMaxCount ? '$badgeMaxCount+' : '$count';
  }

  /// The icon for the destination in the given state.
  IconData iconFor({required bool selected}) => selected ? fillIcon : lineIcon;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NavBarDestination &&
          other.label == label &&
          other.lineIcon == lineIcon &&
          other.fillIcon == fillIcon &&
          other.semanticLabel == semanticLabel &&
          other.tooltip == tooltip &&
          other.showBadge == showBadge &&
          other.badgeLabel == badgeLabel &&
          other.enabled == enabled &&
          other.badgeCount == badgeCount &&
          other.badgeMaxCount == badgeMaxCount &&
          other.accentColor == accentColor &&
          listEquals(other.menuItems, menuItems);

  @override
  int get hashCode => Object.hash(
    label,
    lineIcon,
    fillIcon,
    semanticLabel,
    tooltip,
    showBadge,
    badgeLabel,
    enabled,
    badgeCount,
    badgeMaxCount,
    Object.hashAll(menuItems),
    accentColor,
  );
}

/// One entry of a destination's long-press menu.
@immutable
class NavBarMenuItem {
  /// Creates an entry labelled [label] that runs [onSelected] when chosen.
  const NavBarMenuItem({
    required this.label,
    required this.onSelected,
    this.enabled = true,
  });

  /// The entry's text.
  final String label;

  /// Called when the entry is chosen.
  final VoidCallback onSelected;

  /// Whether the entry can be chosen.
  final bool enabled;

  @override
  bool operator ==(Object other) =>
      other is NavBarMenuItem &&
      other.label == label &&
      other.onSelected == onSelected &&
      other.enabled == enabled;

  @override
  int get hashCode => Object.hash(label, onSelected, enabled);
}

/// Builds a destination's icon in place of the plain `Icon`, for animated or
/// custom artwork (a Lottie, a rive state machine, an [AnimatedIcon]).
///
/// [color] and [size] are the resolved, already-animated values the bar would
/// have given its own icon, so the result looks at home beside the others.
typedef NavBarIconBuilder =
    Widget Function(
      BuildContext context,
      NavBarDestination destination,
      bool selected,
      Color color,
      double size,
    );
