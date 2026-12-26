/// Dropdown presentation modes for Form.io `select` components.
enum FormioSelectPresentation {
  /// `Choices.js`-style inline dropdown card anchored directly to the field via
  /// `OverlayPortal` and `LayerLink` with instant filtering and virtualized
  /// option rows.
  anchored,

  /// Modal bottom-sheet selector with a search header and virtualized option
  /// list, suited for mobile-sheet UX patterns.
  bottomSheet,
}
