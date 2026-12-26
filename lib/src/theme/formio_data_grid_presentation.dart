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
