/// Controls how `FormioDecimal`-backed `number` and `currency` values are
/// serialized inside outbound `submission.data` JSON payloads.
enum FormioDecimalSerialization {
  /// Emits platform-safe 53-bit integers as `int` and fractional or monetary
  /// values as exact base-10 `String`s (for example `"1250.50"`).
  ///
  /// Default mode: preserves 100% backward compatibility and prevents IEEE-754
  /// binary floating-point rounding drift across `SAR` (2 decimals) and `LYD`
  /// (3 decimals).
  exactString,

  /// FinTech-safe hybrid: emits plain `number` components as JSON `num` (`int`
  /// or `double`), while keeping `currency` components as exact base-10
  /// `String`s (`"1250.50"`) so monetary and VAT fields never suffer float
  /// precision drift.
  numbersOnly,

  /// Emits both `number` and `currency` components as JSON `num` (`int` for
  /// 53-bit safe integers, `double` for fractional numbers) to satisfy strict
  /// numeric API contracts (`FastAPI`/`Pydantic` `float`, `Go` `float64`,
  /// `ASP.NET` `System.Text.Json`, `Firestore` numeric range queries, and
  /// official Form.io REST servers).
  ///
  /// Integers exceeding the 53-bit IEEE-754 safe integer range (`2^53 - 1`)
  /// remain exact strings so Web and WebAssembly runtimes never silently
  /// corrupt large identifiers.
  jsonNumber,
}
