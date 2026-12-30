part of 'capsule_nav_bar.dart';

/// The opacity of a disabled destination, as in Material's own disabled state.
const double _kDisabledAlpha = 0.38;

/// How long a badge takes to scale in or out under `animateBadges`.
const Duration _kBadgeDuration = Duration(milliseconds: 200);

/// The gap between a menu entry's icon and its text.
const double _kMenuIconGap = 12;

/// The overlay opacity for a tile in the given interaction states, following
/// Material's own pressed-over-hover-over-focused order.
double _overlayAlpha(Set<WidgetState> states) {
  if (states.contains(WidgetState.pressed)) return 0.12;
  if (states.contains(WidgetState.hovered)) return 0.08;
  if (states.contains(WidgetState.focused)) return 0.10;
  return 0;
}

/// One tappable destination: its icon, its label, and its semantics.
class _DestinationTile extends StatefulWidget {
  const _DestinationTile({
    required this.destination,
    required this.index,
    required this.count,
    required this.theme,
    required this.textTheme,
    required this.selected,
    required this.activeLabelOnly,
    required this.expanded,
    required this.showLabels,
    required this.iconBuilder,
    required this.labelBuilder,
    required this.hideBadgeWhenSelected,
    required this.onLongPress,
    required this.duration,
    required this.curve,
    required this.opensMenuOnTap,
    required this.focusNode,
    required this.animateBadges,
    required this.onTap,
    required this.onDoubleTap,
  });

  final NavBarDestination destination;
  final int index;
  final int count;
  final CapsuleNavBarTheme theme;
  final TextTheme textTheme;
  final bool selected;
  final bool activeLabelOnly;
  final bool expanded;
  final bool showLabels;
  final NavBarIconBuilder? iconBuilder;
  final NavBarLabelBuilder? labelBuilder;
  final bool hideBadgeWhenSelected;

  /// Set while the host listens for long presses.
  final VoidCallback? onLongPress;
  final Duration duration;
  final Curve curve;

  /// Set on the overflow tile, which opens its menu instead of selecting.
  final bool opensMenuOnTap;

  /// Set when the bar drives focus with the arrow keys.
  final FocusNode? focusNode;
  final bool animateBadges;
  final VoidCallback onTap;

  /// Set on the selected destination only.
  final VoidCallback? onDoubleTap;

  /// Whether [other] would draw the same. The tap closure is left out: it is
  /// rebuilt with every bar build but always reaches the same handler. So is
  /// [duration]: every change that animates a tile replaces it anyway.
  bool sameLook(_DestinationTile other) =>
      other.destination == destination &&
      other.index == index &&
      other.count == count &&
      other.theme == theme &&
      other.textTheme == textTheme &&
      other.selected == selected &&
      other.activeLabelOnly == activeLabelOnly &&
      other.expanded == expanded &&
      other.showLabels == showLabels &&
      // A builder may read state this tile cannot see, so it is never cached.
      iconBuilder == null &&
      other.iconBuilder == null &&
      labelBuilder == null &&
      other.labelBuilder == null &&
      other.hideBadgeWhenSelected == hideBadgeWhenSelected &&
      (other.onLongPress == null) == (onLongPress == null) &&
      (other.onDoubleTap == null) == (onDoubleTap == null) &&
      other.curve == curve &&
      other.opensMenuOnTap == opensMenuOnTap &&
      other.focusNode == focusNode &&
      other.animateBadges == animateBadges;

  @override
  State<_DestinationTile> createState() => _DestinationTileState();
}

class _DestinationTileState extends State<_DestinationTile> {
  // The tile's own semantics exclude its children, so the focus state the
  // InkWell reports would otherwise never reach a screen reader.
  bool _focused = false;

  /// Reports the tap, with the platform's own feedback — the one path for the
  /// pointer, the keyboard and an assistive tap alike.
  void _activate() {
    Feedback.forTap(context);
    if (widget.opensMenuOnTap) {
      _openMenu();
    } else {
      widget.onTap();
    }
  }

  /// Opens the destination's long-press menu beside the tile.
  Future<void> _openMenu() async {
    final box = context.findRenderObject()! as RenderBox;
    final overlay =
        Overlay.of(context).context.findRenderObject()! as RenderBox;
    final topLeft = box.localToGlobal(Offset.zero, ancestor: overlay);
    final bottomRight = box.localToGlobal(
      box.size.bottomRight(Offset.zero),
      ancestor: overlay,
    );
    final chosen = await showMenu<VoidCallback>(
      context: context,
      position: RelativeRect.fromRect(
        Rect.fromPoints(topLeft, bottomRight),
        Offset.zero & overlay.size,
      ),
      items: [
        for (final item in widget.destination.menuItems)
          PopupMenuItem<VoidCallback>(
            value: item.onSelected,
            enabled: item.enabled,
            child: item.icon == null
                ? Text(item.label)
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: _kMenuIconGap,
                    children: [
                      Icon(item.icon),
                      Flexible(child: Text(item.label)),
                    ],
                  ),
          ),
      ],
    );
    chosen?.call();
  }

  @override
  Widget build(BuildContext context) {
    CapsuleNavBar.debugOnTileBuild?.call(widget.index);
    final destination = widget.destination;
    final theme = widget.theme;
    final hasMenu = destination.menuItems.isNotEmpty;
    final selected = widget.selected;
    // The overflow slot's dot stands for other pages too, so it is never
    // hidden here; the bar leaves the selected page out of it instead.
    final showBadge =
        destination.hasBadge &&
        !(widget.hideBadgeWhenSelected && selected && !widget.opensMenuOnTap);
    final longPress = hasMenu ? _openMenu : widget.onLongPress;
    final enabled = destination.enabled;
    final accent = selected ? destination.accentColor : null;
    final base0 = accent ?? theme.colorFor(selected: selected);
    final color = enabled
        ? base0
        : base0.withValues(alpha: base0.a * _kDisabledAlpha);

    // The pair is centred in the pill and the label is flexible, so a tall
    // font or a large text scale eats into the label's own box instead of
    // overflowing the bar.
    // "Reduce motion" snaps the size and label change, as it does the pill.
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : widget.duration;
    final showLabel =
        widget.showLabels && (!widget.activeLabelOnly || selected);
    final iconSize =
        theme.iconSize *
        (widget.activeLabelOnly
            ? (selected ? theme.activeIconScale : theme.inactiveIconScale)
            : (widget.expanded && selected ? theme.expandedIconScale : 1));
    // The size only ever changes in the uneven layouts, so the equal one skips
    // the animation widget altogether.
    Widget glyph(BuildContext context, double size) =>
        widget.iconBuilder?.call(context, destination, selected, color, size) ??
        Icon(
          destination.iconFor(selected: selected),
          size: size,
          color: color,
        );
    var icon = widget.expanded
        ? TweenAnimationBuilder<double>(
            tween: Tween(end: iconSize),
            duration: duration,
            curve: widget.curve,
            builder: (context, size, _) => glyph(context, size),
          )
        : glyph(context, iconSize);
    Widget badge(Widget child) {
      final label = destination.effectiveBadgeLabel;
      return Badge(
        key: ValueKey(label),
        backgroundColor: destination.badgeColor ?? theme.badgeColor,
        textColor: theme.badgeTextColor,
        textStyle: theme.badgeTextStyle,
        label: label == null ? null : Text(label),
        child: child,
      );
    }

    if (widget.animateBadges) {
      // Laid over the icon rather than around it, so the badge can come and go
      // without rebuilding the icon beneath.
      icon = Stack(
        clipBehavior: Clip.none,
        children: [
          icon,
          Positioned.fill(
            child: AnimatedSwitcher(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : _kBadgeDuration,
              transitionBuilder: (child, animation) =>
                  ScaleTransition(scale: animation, child: child),
              child: showBadge
                  ? badge(const SizedBox.expand())
                  : const SizedBox.shrink(),
            ),
          ),
        ],
      );
    } else if (showBadge) {
      icon = badge(icon);
    }

    var base = theme.resolvedLabelStyle(widget.textTheme, selected: selected);
    if (accent != null) base = base.copyWith(color: accent);
    final labelScale = !selected
        ? 1.0
        : widget.activeLabelOnly
        ? theme.activeLabelScale
        : widget.expanded
        ? theme.expandedLabelScale
        : 1.0;
    final style = labelScale == 1
        ? base
        : base.copyWith(fontSize: (base.fontSize ?? 12) * labelScale);
    final text =
        widget.labelBuilder?.call(context, destination, selected, style) ??
        Text(
          destination.label,
          // The animated style below owns it in the uneven layout, so the label
          // grows with the selection instead of jumping.
          style: widget.expanded ? null : style,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
        );
    final label = Padding(
      padding: EdgeInsets.only(
        top: widget.activeLabelOnly
            ? theme.activeLabelSpacing
            : theme.iconLabelSpacing,
      ),
      child: widget.expanded
          ? AnimatedDefaultTextStyle(
              style: style,
              duration: duration,
              curve: widget.curve,
              child: text,
            )
          : text,
    );

    Widget content = Padding(
      padding: theme.itemPadding,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          icon,
          // In the active-only mode the label folds away and fades rather than
          // popping out. Otherwise it is plain, as there is nothing to animate.
          if (widget.showLabels)
            Flexible(
              child: !widget.activeLabelOnly
                  ? label
                  : AnimatedSwitcher(
                      duration: duration,
                      switchInCurve: widget.curve,
                      switchOutCurve: widget.curve,
                      transitionBuilder: (child, animation) => SizeTransition(
                        sizeFactor: animation,
                        child: FadeTransition(opacity: animation, child: child),
                      ),
                      child: showLabel
                          ? KeyedSubtree(
                              key: const ValueKey(true),
                              // SizeTransition start-aligns its child, so the
                              // label spans the tile to stay centred.
                              child: SizedBox(
                                width: double.infinity,
                                child: label,
                              ),
                            )
                          : const SizedBox.shrink(key: ValueKey(false)),
                    ),
            ),
        ],
      ),
    );

    final tooltip =
        destination.tooltip ?? (widget.showLabels ? null : destination.label);
    // A disabled destination takes no long press, so it keeps its tooltip.
    if (tooltip != null && !hasMenu && (longPress == null || !enabled)) {
      content = Tooltip(message: tooltip, child: content);
    }

    // "Tab 2 of 3", as Material's own bar announces. The web's tab role already
    // carries the position; and a host without Material localizations simply
    // gets no hint rather than an exception.
    final position = kIsWeb
        ? null
        : Localizations.of<MaterialLocalizations>(
            context,
            MaterialLocalizations,
          )?.tabLabel(tabIndex: widget.index + 1, tabCount: widget.count);

    return Semantics(
      role: SemanticsRole.tab,
      button: true,
      selected: selected,
      focusable: true,
      focused: _focused,
      label: destination.semanticLabel ?? destination.label,
      hint: position,
      value: showBadge
          ? destination.badgeSemanticLabel ?? destination.effectiveBadgeLabel
          : null,
      excludeSemantics: true,
      enabled: enabled ? null : false,
      onTap: enabled ? _activate : null,
      onLongPress: enabled ? longPress : null,
      // A transparent Material of its own, so the ink from the tap lands over
      // the indicator instead of on some far-away ancestor underneath it.
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          focusNode: widget.focusNode,
          // InkWell brings the keyboard with it: the tile takes focus in the
          // traversal order and answers Enter and Space, which a bare
          // GestureDetector never did.
          onTap: enabled ? _activate : null,
          onDoubleTap: enabled ? widget.onDoubleTap : null,
          onLongPress: enabled ? longPress : null,
          onFocusChange: (focused) => setState(() => _focused = focused),
          customBorder: theme.resolvedIndicatorShape,
          overlayColor: WidgetStateProperty.resolveWith(
            (states) => base0.withValues(alpha: _overlayAlpha(states)),
          ),
          child: content,
        ),
      ),
    );
  }
}
