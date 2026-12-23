# Changelog

All notable changes to `formio_flutter` are documented in this file.

## Unreleased

* **Fix:** `number`/`currency` values are now added numerically inside `calculateValue` expressions (`data.subtotal + data.vatAmount` no longer concatenates strings).
* **Fix:** calculated `currency` values are quantized to their preset (`SAR` 2-decimal `awayFromZero`, `LYD` 3-decimal truncation) so stored values match displayed values.
* **Fix:** text and number inputs inside `datagrid`/`editgrid` rows keep partially typed decimals instead of reformatting on every keystroke.
* **Fix:** the signature pad claims the gesture arena immediately, so vertical strokes no longer scroll the enclosing form.
* **Fix:** `prefix`/`suffix` adornments (such as `+966` or `SAR`) stay visible on empty inputs.
* **Improvement:** `FormioController.updateSchema` preserves the active wizard step when the new schema has enough pages.
* **Feature:** `FormioSubmissionViewer.optionOverrides` resolves labels for remote (`dataSrc: 'url'`) selects; `file` values render as attachment names.

## 1.0.0

* Initial stable release of `formio_flutter` architected by Naji Ezzeldien (`najiezzeldien`).
* **O(1) Granular Reactive Engine**: `FormioController` backed by per-field `ValueNotifier<FormioFieldState>` instances to prevent full-form rebuilds.
* **Virtualized & Adaptive Rendering**: `FormioForm` and `FormioForm.sliver` supporting Material 3, Cupertino, Light/Dark themes, and responsive 12-column layouts.
* **Multi-Step Wizard Engine**: Built-in `FormioWizardStepper` with per-page validation, progress indicators, and smart error auto-scrolling.
* **Zero-Latency Read-Only Viewer**: `FormioSubmissionViewer` capable of rendering raw submission JSON immediately and upgrading seamlessly when a `FormioSchema` arrives.
* **Pure-Dart JSONLogic & Expression Engine**: Safe evaluation of conditional visibility, calculated values, and validation rules without native JS FFI dependencies (100% compatible with Android 15/16 16KB ELF page sizes and WebAssembly).
* **Financial Precision & Bilingual RTL/LTR**: `FormioDecimal` exact `BigInt`-scaled decimal arithmetic (`SAR`, `LYD`, `USD`, `EUR`), automatic Western digits normalization (`0123456789`), UTC-to-timezone boundary formatting, and extensible `FormioLocalizations` (`ar` and `en`).
* **Design-System Extensibility**: `FormioComponentRegistry` for overriding any component type or field key, alongside clean `FormioNetworkAdapter` and `FormioFileAdapter` interfaces.
