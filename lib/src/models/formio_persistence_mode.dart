/// Persistence policy declared by a Form.io component's `persistent` property.
enum FormioPersistenceMode {
  /// Included in outbound server submissions (`"persistent": true`, default).
  server,

  /// Excluded from outbound server submissions (`"persistent": false`).
  none,

  /// Retained in client memory for live expressions, conditionals, and
  /// cross-field validation (such as `confirmPassword`), while excluded from
  /// outbound server submissions (`"persistent": "client-only"`).
  clientOnly;

  /// Whether values bound to this persistence mode are included in outbound
  /// `toSubmissionMap()` payloads by default.
  bool get isSubmittedToServer => this == FormioPersistenceMode.server;

  /// Parses a Form.io JSON `persistent` property (`bool` or `String`).
  static FormioPersistenceMode fromJson(Object? raw) {
    if (raw == null || raw == true) return FormioPersistenceMode.server;
    if (raw == false) return FormioPersistenceMode.none;
    final normalized = raw.toString().trim().toLowerCase();
    return switch (normalized) {
      'false' || 'none' => FormioPersistenceMode.none,
      'client-only' || 'clientonly' => FormioPersistenceMode.clientOnly,
      _ => FormioPersistenceMode.server,
    };
  }
}
