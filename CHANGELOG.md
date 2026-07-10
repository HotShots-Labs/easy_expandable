## 0.1.0

Initial release.

* `Expandable` — wrap any widget in a tappable expand/collapse container.
* Smooth reveal via `ClipRect` + animated height factor (content slides, no fade
  flicker).
* Controlled and uncontrolled modes (`isExpanded` / `initiallyExpanded`).
* `onExpansionChanged` callback.
* Lazy body building, with `maintainState` to keep collapsed content in the tree.
* Configurable `duration`, `curve`, `crossAxisAlignment`, and `revealAlignment`.
* Accessible header exposed as an expandable button.
* `ExpandableController` for programmatic `expand()` / `collapse()` / `toggle()`.
* `ExpandableGroup` + `ExpandableGroupController` for accordions (one open at a
  time, or `allowMultiple`), with `collapseAll` / `expandAll`.
* `ExpandableHeader` — an optional ready-made header (title + auto-rotating
  chevron) for the common case; fully custom headers remain the default.
