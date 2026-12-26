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
