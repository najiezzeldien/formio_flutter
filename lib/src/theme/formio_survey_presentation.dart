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
