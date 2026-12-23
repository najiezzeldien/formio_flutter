# Changelog

All notable changes to `formio_flutter` are documented in this file.

## 1.0.0

* Initial stable release of `formio_flutter` architected by Naji Ezzeldien (`najiezzeldien`).
* **O(1) Granular Reactive Engine**: `FormioController` backed by per-field `ValueNotifier<FormioFieldState>` instances to prevent full-form rebuilds.
* **Virtualized & Adaptive Rendering**: `FormioForm` and `FormioForm.sliver` supporting Material 3, Cupertino, Light/Dark themes, and responsive 12-column layouts.
* **Multi-Step Wizard Engine**: Built-in `FormioWizardStepper` with per-page validation, progress indicators, and smart error auto-scrolling.
* **Zero-Latency Read-Only Viewer**: `FormioSubmissionViewer` capable of rendering raw submission JSON immediately and upgrading seamlessly when a `FormioSchema` arrives.
* **Pure-Dart JSONLogic & Expression Engine**: Safe evaluation of conditional visibility, calculated values, and validation rules without native JS FFI dependencies (100% compatible with Android 15/16 16KB ELF page sizes and WebAssembly).
* **Financial Precision & Bilingual RTL/LTR**: `FormioDecimal` exact `BigInt`-scaled decimal arithmetic (`SAR`, `LYD`, `USD`, `EUR`), automatic Western digits normalization (`0123456789`), UTC-to-timezone boundary formatting, and extensible `FormioLocalizations` (`ar` and `en`).
* **Design-System Extensibility**: `FormioComponentRegistry` for overriding any component type or field key, alongside clean `FormioNetworkAdapter` and `FormioFileAdapter` interfaces.
