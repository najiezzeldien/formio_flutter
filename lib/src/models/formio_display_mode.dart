/// Top-level rendering mode specified by a Form.io schema's `display` field.
enum FormioDisplayMode {
  /// Single-page continuous vertical or sliver form (`"form"`).
  form,

  /// Multi-step paged wizard where top-level panels represent pages (`"wizard"`).
  wizard,

  /// Static PDF-style or read-only presentation (`"pdf"` / read-only).
  pdf;

  /// Resolves a [FormioDisplayMode] from a raw Form.io `display` JSON value.
  static FormioDisplayMode fromJson(Object? raw) {
    final normalized = (raw?.toString() ?? 'form').trim().toLowerCase();
    return switch (normalized) {
      'wizard' => FormioDisplayMode.wizard,
      'pdf' => FormioDisplayMode.pdf,
      _ => FormioDisplayMode.form,
    };
  }
}
