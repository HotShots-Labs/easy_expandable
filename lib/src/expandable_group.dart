import 'package:flutter/material.dart';

import 'expandable.dart';

/// One entry in an [ExpandableGroup]: a header builder plus its body.
class ExpandableGroupChild {
  /// Creates a group entry.
  const ExpandableGroupChild({required this.header, required this.body});

  /// Builds this entry's tappable header. Receives its expanded state.
  final ExpandableHeaderBuilder header;

  /// The content revealed when this entry is expanded.
  final Widget body;
}

/// Coordinates which entries of an [ExpandableGroup] are expanded.
///
/// By default the group behaves as an accordion — expanding one entry collapses
/// the others. Set [allowMultiple] on the [ExpandableGroup] to let several stay
/// open at once.
///
/// Create it in a [State] and dispose it there, like any [ChangeNotifier], or
/// omit it and let the group manage one internally.
class ExpandableGroupController extends ChangeNotifier {
  /// Creates a group controller, optionally starting with some entries open.
  ExpandableGroupController({Iterable<int>? initialExpanded})
      : _expanded = <int>{...?initialExpanded};

  final Set<int> _expanded;
  bool _allowMultiple = false;
  int _itemCount = 0;

  /// The indexes that are currently expanded.
  Set<int> get expandedIndexes => Set<int>.unmodifiable(_expanded);

  /// Whether the entry at [index] is expanded.
  bool isExpanded(int index) => _expanded.contains(index);

  /// Expands the entry at [index]. In accordion mode this collapses the rest.
  void expand(int index) {
    if (_expanded.contains(index)) {
      return;
    }
    if (!_allowMultiple) {
      _expanded.clear();
    }
    _expanded.add(index);
    notifyListeners();
  }

  /// Collapses the entry at [index].
  void collapse(int index) {
    if (_expanded.remove(index)) {
      notifyListeners();
    }
  }

  /// Toggles the entry at [index].
  void toggle(int index) =>
      _expanded.contains(index) ? collapse(index) : expand(index);

  /// Collapses every entry.
  void collapseAll() {
    if (_expanded.isEmpty) {
      return;
    }
    _expanded.clear();
    notifyListeners();
  }

  /// Expands every entry. No-op unless the group allows multiple open entries.
  void expandAll() {
    if (!_allowMultiple || _expanded.length == _itemCount) {
      return;
    }
    _expanded
      ..clear()
      ..addAll(List<int>.generate(_itemCount, (int i) => i));
    notifyListeners();
  }

  /// Reconciles internal bookkeeping with the owning [ExpandableGroup]. Called
  /// by the group; does not notify listeners.
  void _configure({required int itemCount, required bool allowMultiple}) {
    _itemCount = itemCount;
    _allowMultiple = allowMultiple;
    _expanded.removeWhere((int i) => i < 0 || i >= itemCount);
    if (!allowMultiple && _expanded.length > 1) {
      final int keep = _expanded.first;
      _expanded
        ..clear()
        ..add(keep);
    }
  }
}

/// A vertical list of expandable entries that expand and collapse as a set.
///
/// Defaults to accordion behavior (one open at a time). Pass [allowMultiple] to
/// let several stay open, and an [ExpandableGroupController] to drive it from
/// the outside (e.g. "collapse all").
class ExpandableGroup extends StatefulWidget {
  /// Creates a group of expandable entries.
  const ExpandableGroup({
    required this.children,
    this.controller,
    this.allowMultiple = false,
    this.initialExpandedIndexes = const <int>[],
    this.onExpansionChanged,
    this.duration = const Duration(milliseconds: 200),
    this.curve = Curves.easeOut,
    this.maintainState = false,
    this.crossAxisAlignment = CrossAxisAlignment.stretch,
    this.separatorBuilder,
    super.key,
  });

  /// The entries, in order.
  final List<ExpandableGroupChild> children;

  /// Drives which entries are open. If omitted, one is managed internally.
  final ExpandableGroupController? controller;

  /// Whether more than one entry may be open at once. Defaults to `false`
  /// (accordion).
  final bool allowMultiple;

  /// Entries to open initially. Used only when [controller] is omitted.
  final List<int> initialExpandedIndexes;

  /// Called with the entry index and its requested state on each tap.
  final void Function(int index, bool isExpanded)? onExpansionChanged;

  /// Animation duration for every entry.
  final Duration duration;

  /// Animation curve for every entry.
  final Curve curve;

  /// Whether collapsed bodies stay in the tree. See [Expandable.maintainState].
  final bool maintainState;

  /// Column alignment of the whole group.
  final CrossAxisAlignment crossAxisAlignment;

  /// Builds a separator placed before every entry except the first.
  final IndexedWidgetBuilder? separatorBuilder;

  @override
  State<ExpandableGroup> createState() => _ExpandableGroupState();
}

class _ExpandableGroupState extends State<ExpandableGroup> {
  ExpandableGroupController? _internalController;

  ExpandableGroupController get _effective =>
      widget.controller ?? _internalController!;

  @override
  void initState() {
    super.initState();
    if (widget.controller == null) {
      _internalController = ExpandableGroupController(
        initialExpanded: widget.initialExpandedIndexes,
      );
    }
    _configure();
    _effective.addListener(_handleChanged);
  }

  @override
  void didUpdateWidget(covariant ExpandableGroup oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) {
      (oldWidget.controller ?? _internalController)
          ?.removeListener(_handleChanged);
      if (widget.controller != null) {
        _internalController?.dispose();
        _internalController = null;
      } else {
        _internalController ??= ExpandableGroupController(
          initialExpanded: widget.initialExpandedIndexes,
        );
      }
      _effective.addListener(_handleChanged);
    }
    _configure();
  }

  @override
  void dispose() {
    _effective.removeListener(_handleChanged);
    _internalController?.dispose();
    super.dispose();
  }

  void _configure() => _effective._configure(
        itemCount: widget.children.length,
        allowMultiple: widget.allowMultiple,
      );

  void _handleChanged() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final List<Widget> rows = <Widget>[];
    for (int i = 0; i < widget.children.length; i++) {
      final int index = i;
      final ExpandableGroupChild child = widget.children[index];
      if (index > 0 && widget.separatorBuilder != null) {
        rows.add(widget.separatorBuilder!(context, index));
      }
      rows.add(
        Expandable(
          isExpanded: _effective.isExpanded(index),
          onExpansionChanged: (bool value) {
            _effective.toggle(index);
            widget.onExpansionChanged?.call(index, value);
          },
          duration: widget.duration,
          curve: widget.curve,
          maintainState: widget.maintainState,
          header: child.header,
          child: child.body,
        ),
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: widget.crossAxisAlignment,
      children: rows,
    );
  }
}
