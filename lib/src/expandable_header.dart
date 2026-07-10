import 'package:flutter/material.dart';

/// A ready-made, lightly customizable header for [Expandable].
///
/// Drop it into the header builder and it renders a [ListTile]-style row with a
/// chevron that rotates as the body opens:
///
/// ```dart
/// Expandable(
///   header: (context, isExpanded) =>
///       ExpandableHeader(title: const Text('Section'), isExpanded: isExpanded),
///   child: ...,
/// )
/// ```
///
/// This is entirely optional. For a fully custom header, ignore this widget and
/// build whatever you want in the `header` callback — [ExpandableHeader] just
/// covers the common case so you do not have to wire up the chevron yourself.
class ExpandableHeader extends StatelessWidget {
  /// Creates a standard expandable header.
  const ExpandableHeader({
    required this.title,
    required this.isExpanded,
    this.leading,
    this.subtitle,
    this.trailing,
    this.icon = Icons.expand_more,
    this.showIcon = true,
    this.iconExpandedTurns = 0.5,
    this.iconTurnsDuration = const Duration(milliseconds: 200),
    this.iconTurnsCurve = Curves.easeOut,
    this.contentPadding,
    super.key,
  });

  /// The primary content of the header.
  final Widget title;

  /// The current expanded state, used to drive the chevron rotation.
  ///
  /// Pass the value the header builder receives.
  final bool isExpanded;

  /// An optional widget shown before the [title].
  final Widget? leading;

  /// Optional secondary content shown below the [title].
  final Widget? subtitle;

  /// Replaces the default rotating chevron entirely when non-null.
  final Widget? trailing;

  /// The icon used for the default chevron.
  final IconData icon;

  /// Whether to show the default chevron. Ignored when [trailing] is set.
  final bool showIcon;

  /// How far the chevron rotates when expanded, in turns (0.5 = 180°).
  final double iconExpandedTurns;

  /// Duration of the chevron rotation.
  final Duration iconTurnsDuration;

  /// Curve of the chevron rotation.
  final Curve iconTurnsCurve;

  /// Padding around the header content. Defaults to [ListTile]'s own padding.
  final EdgeInsetsGeometry? contentPadding;

  @override
  Widget build(BuildContext context) {
    Widget? effectiveTrailing = trailing;
    if (effectiveTrailing == null && showIcon) {
      effectiveTrailing = AnimatedRotation(
        turns: isExpanded ? iconExpandedTurns : 0.0,
        duration: iconTurnsDuration,
        curve: iconTurnsCurve,
        child: Icon(icon),
      );
    }
    return ListTile(
      leading: leading,
      title: title,
      subtitle: subtitle,
      trailing: effectiveTrailing,
      contentPadding: contentPadding,
    );
  }
}
