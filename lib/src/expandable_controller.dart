import 'package:flutter/foundation.dart';

/// Drives a single [Expandable] from the outside and notifies listeners when
/// its state changes.
///
/// Pass an instance to `Expandable(controller: ...)` to open, close, or toggle
/// it programmatically — without holding a `bool` and calling `setState`
/// yourself. Works like [TextEditingController]: create it in a [State], use
/// it, and dispose it in `dispose`.
///
/// ```dart
/// final controller = ExpandableController(initialExpanded: true);
/// // ...
/// controller.toggle();
/// ```
class ExpandableController extends ChangeNotifier {
  /// Creates a controller, optionally starting expanded.
  ExpandableController({bool initialExpanded = false})
      : _isExpanded = initialExpanded;

  bool _isExpanded;

  /// Whether the attached [Expandable] is currently expanded.
  ///
  /// Setting this notifies listeners (and animates the widget) only when the
  /// value actually changes.
  bool get isExpanded => _isExpanded;

  set isExpanded(bool value) {
    if (value == _isExpanded) {
      return;
    }
    _isExpanded = value;
    notifyListeners();
  }

  /// Expands the attached [Expandable].
  void expand() => isExpanded = true;

  /// Collapses the attached [Expandable].
  void collapse() => isExpanded = false;

  /// Flips the current state.
  void toggle() => isExpanded = !_isExpanded;
}
