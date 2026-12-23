/// Visual adaptation strategy used by built-in `formio_flutter` components.
enum FormioVisualStyle {
  /// Automatically adapts switches and activity indicators to iOS/macOS
  /// Cupertino idioms while keeping Material 3 surfaces elsewhere.
  adaptive,

  /// Renders Material 3 controls across all platforms.
  material,

  /// Prefers Cupertino controls and sheets across all platforms.
  cupertino,
}
