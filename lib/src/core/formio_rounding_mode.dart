/// Rounding strategies applied to [FormioDecimal] monetary and numeric values.
///
/// Choose [awayFromZero] for Saudi Riyal (`SAR` / ZATCA) calculations, and
/// [downwardTruncation] for Libyan Dinar (`LYD`) spendable wallet balances.
library;

/// Defines how fractional digits beyond a target scale are rounded.
enum FormioRoundingMode {
  /// Rounds halves away from zero (standard commercial and ZATCA VAT rounding).
  awayFromZero,

  /// Truncates extra fractional digits toward zero without rounding up.
  downwardTruncation,

  /// Rounds halves toward the nearest even digit (banker's rounding).
  halfEven,
}
