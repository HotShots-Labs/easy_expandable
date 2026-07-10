import 'package:flutter/material.dart';

import 'expandable_controller.dart';

/// Signature for building the always-visible header of an [Expandable].
///
/// The [isExpanded] flag reflects the current (target) state of the body, so
/// the header can react to it — for example by rotating a chevron.
typedef ExpandableHeaderBuilder = Widget Function(
    BuildContext context, bool isExpanded);

/// Wraps any [child] widget so it can be revealed and hidden with a smooth
/// slide animation when the [header] is tapped.
///
/// The header is always visible and tappable; the child is clipped and its
/// height is animated between zero and its natural size, so the content slides
/// out from under the header rather than fading in place.
///
/// ## Controlled vs. uncontrolled
///
/// [Expandable] works in two modes, chosen by whether [isExpanded] is provided:
///
/// * **Uncontrolled** ([isExpanded] is `null`): the widget owns its state.
///   Pass [initiallyExpanded] for the starting value and, optionally,
///   [onExpansionChanged] to observe changes.
///
/// * **Controlled** ([isExpanded] is non-null): the parent owns the state. The
///   widget renders exactly the value it is given and reports tap intent via
///   [onExpansionChanged]; the parent is responsible for updating [isExpanded].
///   If the parent never updates it, the body will not move — this is what
///   enables coordinating several tiles (e.g. an accordion).
///
/// This mirrors how [Switch] and [Checkbox] expose `value`/`onChanged`.
class Expandable extends StatefulWidget {
  /// Creates an expand/collapse container around [child].
  const Expandable({
    required this.header,
    required this.child,
    this.initiallyExpanded = false,
    this.isExpanded,
    this.controller,
    this.onExpansionChanged,
    this.duration = const Duration(milliseconds: 200),
    this.curve = Curves.easeOut,
    this.maintainState = false,
    this.crossAxisAlignment = CrossAxisAlignment.start,
    this.revealAlignment = Alignment.topCenter,
    super.key,
  }) : assert(
          controller == null || isExpanded == null,
          'Provide either a controller or isExpanded, not both.',
        );

  /// Builds the always-visible, tappable header. Receives the current expanded
  /// state so it can react to it.
  final ExpandableHeaderBuilder header;

  /// The content revealed when expanded.
  final Widget child;

  /// The starting state in the uncontrolled mode.
  ///
  /// Ignored when [isExpanded] is non-null.
  final bool initiallyExpanded;

  /// When non-null, switches [Expandable] into controlled mode: the widget
  /// renders this value and never changes it on its own.
  ///
  /// Must be `null` when [controller] is provided.
  final bool? isExpanded;

  /// Drives the widget programmatically via [ExpandableController.expand],
  /// [ExpandableController.collapse], and [ExpandableController.toggle].
  ///
  /// When provided, the controller owns the state: tapping the header updates
  /// it, and external calls animate the widget. Must be `null` when
  /// [isExpanded] is provided.
  final ExpandableController? controller;

  /// Called with the requested new state whenever the header is tapped.
  ///
  /// In controlled mode the parent must update [isExpanded] in response, or
  /// nothing will move.
  final ValueChanged<bool>? onExpansionChanged;

  /// Duration of the reveal/collapse animation.
  final Duration duration;

  /// Curve of the reveal/collapse animation.
  final Curve curve;

  /// Whether to keep [child] in the widget tree while collapsed.
  ///
  /// Defaults to `false`, so a collapsed body is fully removed and never built
  /// — cheaper for heavy content. Set to `true` to preserve its state (scroll
  /// offset, text fields, etc.) across collapses.
  final bool maintainState;

  /// Alignment of the [Column] holding the header and body.
  final CrossAxisAlignment crossAxisAlignment;

  /// The point from which the body appears to slide out while animating.
  final Alignment revealAlignment;

  @override
  State<Expandable> createState() => _ExpandableState();
}

class _ExpandableState extends State<Expandable>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Animation<double> _heightFactor;

  /// Internal state, only meaningful in uncontrolled mode.
  late bool _internalExpanded;

  bool get _expanded {
    if (widget.controller != null) {
      return widget.controller!.isExpanded;
    }
    return widget.isExpanded ?? _internalExpanded;
  }

  @override
  void initState() {
    super.initState();
    _internalExpanded = widget.initiallyExpanded;
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
      value: _expanded ? 1.0 : 0.0,
    );
    _heightFactor = _controller.drive(CurveTween(curve: widget.curve));
    widget.controller?.addListener(_handleControllerChanged);
  }

  @override
  void didUpdateWidget(covariant Expandable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.duration != oldWidget.duration) {
      _controller.duration = widget.duration;
    }
    if (widget.curve != oldWidget.curve) {
      _heightFactor = _controller.drive(CurveTween(curve: widget.curve));
    }

    if (widget.controller != oldWidget.controller) {
      oldWidget.controller?.removeListener(_handleControllerChanged);
      widget.controller?.addListener(_handleControllerChanged);
      // Leaving controller mode: adopt its last value so the internal flag,
      // the header, and the animation stay consistent.
      if (widget.controller == null && oldWidget.controller != null) {
        _internalExpanded = oldWidget.controller!.isExpanded;
      }
      _animateTo(_expanded);
      return;
    }

    if (widget.controller == null) {
      if (widget.isExpanded != null) {
        // Controlled by prop: follow the parent's value.
        if (widget.isExpanded != oldWidget.isExpanded) {
          _animateTo(widget.isExpanded!);
        }
      } else if (oldWidget.isExpanded != null) {
        // Switched controlled -> uncontrolled: adopt the last shown state so the
        // internal flag, the animation, and the header stay in sync instead of
        // falling back to the stale initiallyExpanded value.
        _internalExpanded = oldWidget.isExpanded!;
      }
    }
  }

  @override
  void dispose() {
    widget.controller?.removeListener(_handleControllerChanged);
    _controller.dispose();
    super.dispose();
  }

  void _handleControllerChanged() {
    _animateTo(widget.controller!.isExpanded);
    setState(() {}); // Refresh the header and semantics.
  }

  void _animateTo(bool expand) {
    if (expand) {
      _controller.forward();
    } else {
      _controller.reverse();
    }
  }

  void _handleTap() {
    final bool requested = !_expanded;
    if (widget.controller != null) {
      // Controller mode: mutate it; its listener animates and rebuilds us.
      widget.controller!.isExpanded = requested;
    } else if (widget.isExpanded == null) {
      // Uncontrolled: we own the state, so drive the animation ourselves.
      setState(() => _internalExpanded = requested);
      _animateTo(requested);
    }
    // In every mode, report intent. In prop-controlled mode the parent updating
    // isExpanded is what triggers didUpdateWidget -> _animateTo.
    widget.onExpansionChanged?.call(requested);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: widget.crossAxisAlignment,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Semantics(
          button: true,
          expanded: _expanded,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _handleTap,
            child: widget.header(context, _expanded),
          ),
        ),
        AnimatedBuilder(
          animation: _controller,
          builder: (BuildContext context, Widget? _) {
            // Lazily drop the body once fully collapsed unless asked to keep it.
            final bool keepBody =
                widget.maintainState || !_controller.isDismissed;
            return ClipRect(
              child: Align(
                alignment: widget.revealAlignment,
                heightFactor: _heightFactor.value.clamp(0.0, 1.0),
                child: keepBody
                    ? widget.child
                    : const SizedBox(width: double.infinity),
              ),
            );
          },
        ),
      ],
    );
  }
}
