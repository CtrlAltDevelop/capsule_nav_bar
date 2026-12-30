part of 'capsule_nav_bar.dart';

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
    required this.selectedIndex,
    required this.moreSlot,
    required this.centerAction,
    required this.animateBadges,
    required this.hideBadgeWhenSelected,
    required this.focusNodeOf,
    required this.onDrag,
    required this.onDragEnd,
    required this.onDragCancel,
    required this.activeLabelOnly,
    required this.expanded,
    required this.vertical,
    required this.showLabels,
    required this.iconBuilder,
    required this.labelBuilder,
    required this.indicatorBuilder,
    required this.itemExtent,
    required this.onTap,
    required this.onDoubleTap,
    required this.onLongPress,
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

  /// Index of the selection into the host's destinations, overflow included.
  final int selectedIndex;
  final Widget? centerAction;
  final bool animateBadges;
  final bool hideBadgeWhenSelected;
  final NavBarLabelBuilder? labelBuilder;
  final NavBarIndicatorBuilder? indicatorBuilder;
  final ValueChanged<int>? onLongPress;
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

    final custom = indicatorBuilder;
    final indicator = custom == null
        ? _IndicatorFill(theme: theme, accent: accent)
        : ExcludeSemantics(
            child: Builder(
              builder: (context) => custom(context, selectedIndex),
            ),
          );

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
              labelBuilder: labelBuilder,
              hideBadgeWhenSelected: hideBadgeWhenSelected,
              onLongPress: onLongPress == null ? null : () => onLongPress!(i),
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
          final mainExtent = vertical
              ? constraints.maxHeight
              : constraints.maxWidth;
          final gap = (count - 1) * theme.itemSpacing >= mainExtent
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
                    child: RepaintBoundary(child: indicator),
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
          // A rail squeezed shorter than it wants shrinks its slots, and the
          // indicator and the drag targets have to shrink with them.
          final slotHeight = vertical && constraints.hasBoundedHeight
              ? math.max(0.0, (mainExtent - (count - 1) * gap) / count)
              : itemExtent;
          final extent = (vertical ? slotHeight : itemWidth) + gap;
          return draggable(
            (i) => slotOf(i) * extent,
            Stack(
              children: [
                _Indicator(
                  duration: duration,
                  curve: curve,
                  width: itemWidth,
                  height: vertical ? slotHeight : null,
                  alignment: CapsuleNavBar.indicatorAlignment(
                    activeSlot,
                    count,
                  ),
                  child: indicator,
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
    required this.child,
    required this.duration,
    required this.curve,
    required this.width,
    required this.alignment,
    this.height,
  });

  final Widget child;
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
            child: child,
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
