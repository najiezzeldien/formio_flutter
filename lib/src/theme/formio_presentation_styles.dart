/// Layout strategies for Form.io `radio` option groups.
enum FormioRadioLayout {
  /// Respects each component's Form.io `inline` schema flag (`inline: true`
  /// renders a horizontal wrap row; `inline: false` renders vertical cards).
  auto,

  /// Renders radio options horizontally in a wrapping inline row.
  inline,

  /// Renders radio options vertically as full-width interactive option cards.
  stacked,
}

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

/// Layout presentation modes for Form.io `datagrid` and `editgrid` components.
enum FormioDataGridPresentation {
  /// Automatically switches between [table] on viewports wider than
  /// `FormioThemeData.compactBreakpoint` and [cards] on compact viewports.
  adaptive,

  /// Horizontally scrollable enterprise data-entry table with a themed header
  /// row, compact chromeless cells, and an add-row button.
  table,

  /// Vertically stacked repeating row cards with `#1`, `#2` badges and full
  /// field labels.
  cards,
}

/// Layout presentation modes for Form.io `survey` components.
enum FormioSurveyPresentation {
  /// Automatically switches between [matrix] on viewports wider than
  /// `FormioThemeData.compactBreakpoint` and [cards] on compact viewports.
  adaptive,

  /// Horizontally scrollable evaluation matrix table with questions as rows and
  /// rating choices as radio columns.
  matrix,

  /// Vertically stacked question cards with `ChoiceChip` options.
  cards,
}

/// Trigger presentation modes for Form.io `file` upload components.
enum FormioFilePresentation {
  /// Outlined dropzone card with upload icon, prompt text, and attached file
  /// tiles beneath.
  dropzone,

  /// Compact `OutlinedButton.icon` trigger with attached file tiles beneath.
  button,
}
