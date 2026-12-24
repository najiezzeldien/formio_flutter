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
* **Fix:** children of a conditionally hidden (or `hidden`) panel inherit its visibility, so they are excluded from validation and `clearOnHide` submissions.
* **Fix:** submit and wizard validation reveal the first invalid field even when it is not mounted yet (lazy `ListView`/`FormioForm.sliver`) or lives on an earlier wizard page.
* **Fix:** `FormioForm` rebuilds when an external `FormioController` calls `updateSchema`/`reset`.
* **Fix:** keyless duplicate layout components (buttons, content) no longer collide on `GlobalKey`s.
* **Fix:** stale remote option responses are discarded when a newer request is in flight.
* **Security:** malformed rules can no longer crash the host app (evaluation failures fall back safely), and pathological exponents such as `1e999999999` are rejected instead of freezing the UI isolate.
* **Performance:** conditional/calculation passes only visit reactive components and skip entirely when the schema has none; validation snapshots and `onChanged` payloads are built only when needed; compiled regex patterns are cached; `FormioThemeData` now has value equality so `FormioTheme` stops notifying identical tokens; the signature pad repaints through a `RepaintBoundary` without rebuilding widgets per pointer move.
* **UX:** text/number fields dismiss the keyboard on outside taps (iOS numeric pads have no return key) and on scroll drag, expose autofill hints, and disable autocorrect for email/URL/phone/password; multi-select sheets use a localized `doneLabel`; the signature pad is announced by screen readers.
* **Dependencies:** removed the unused `intl` dependency from the package.
* **Web/WASM:** integral results are exposed as `int` only when exactly representable on every platform (`FormioDecimal.toSafeInt` / `toJsonValue`); larger values stay exact base-10 strings instead of silently losing precision in JavaScript doubles. Key humanization no longer relies on regex lookbehind (unsupported by older Safari engines). The full test suite now runs on both the Dart VM and Chrome.
* **iOS/macOS:** on iOS, adaptive `datetime`/`time` fields open native-feeling Cupertino wheels with localized Cancel/Done actions (macOS keeps the pointer-friendly Material calendar; `FormioVisualStyle.cupertino` forces wheels everywhere; Material pickers are used whenever Cupertino localizations are missing); `time` pickers now start from the stored `HH:mm` value.
* **Desktop & web:** wizard steps and `tabs` chips wrap instead of scrolling horizontally (mouse users could not reach hidden steps); the signature pad shows a precise pointer cursor.
* **Example:** added Linux and Windows runners and branded web metadata so the studio runs on all six supported platforms.
* **Packaging:** `LICENSE` now carries the verbatim Apache-2.0 text so pub.dev detects the OSI-approved license (attribution remains in `NOTICE`); verified 160/160 pana points, WASM-ready, and a clean `pub publish --dry-run` on Flutter 3.50.4 / Dart 3.14.4 (latest stable).
* **Feature:** upgraded `FormioExpressionEvaluator` to an AST-cached, step-budget-bounded pure-Dart JavaScript subset interpreter supporting multi-line `if`/`else`, `for`/`for..of`/`while` loops, closures, `Array.reduce`/`map`/`filter`/`some`/`every`, Moment.js date math (`moment(a).diff(moment(b), 'days')`, `.add`, `.subtract`, `.isBefore`, `.format`), `new Date(...)`, `Math.*`, `RegExp` literals, `tafqeet(...)`, and host-registered `FormioCustomFunction` callbacks (`customFunctions` on `FormioForm`, `FormioController`, and `FormioSubmissionViewer`).
* **Feature:** added `FormioTafqeet` deterministic bilingual (`ar` / `en`) amount-in-words converter backed by exact `BigInt` `FormioDecimal` units (`SAR`, `LYD`, `USD`, `EUR`).
* **Feature:** added `respectConditionals`, `showCurrencyInWords`, `fieldFilter`, `fieldRowBuilder`, `headerBuilder`, and `footerBuilder` to `FormioSubmissionViewer` (plus empty-DataGrid panel suppression), and added `FormioTimezone.formatIsoString` to preserve naive server timestamps alongside offset/UTC instants.
* **Feature:** `FormioConditionalRule.isVisible` is now the single conditional engine shared by `FormioController` and `FormioSubmissionViewer`, adding Form.io v5 `conjunction` + `conditions[]` (`isEqual`, `isNotEqual`, `isEmpty`, `isNotEmpty`, `includes`, `notIncludes`, `startsWith`, `endsWith`, numeric and date comparisons) and matching legacy `when`/`eq` against multi-select arrays, `selectboxes` maps, booleans, and numbers.
* **Fix:** JavaScript expressions keep intermediate decimals numeric (`a * b + c * d`, `Array.reduce`, `+=`, `Math.*`) instead of concatenating strings, and `JSON.stringify` / custom functions receive plain JSON values.
* **RTL:** `FormioSubmissionViewer` renders Latin values (amounts, dates, emails, IDs) as isolated LTR runs in Arabic layouts (`2026/12/24 12:30` and `1,250.50 SAR` no longer flip); phone, email, URL, and password inputs type LTR, and phone/number/currency inputs with Latin affixes keep `+966 5…` / `1250.50 SAR` order.

## 1.0.0

* Initial stable release of `formio_flutter` architected by Naji Ezzeldien (`najiezzeldien`).
* **O(1) Granular Reactive Engine**: `FormioController` backed by per-field `ValueNotifier<FormioFieldState>` instances to prevent full-form rebuilds.
* **Virtualized & Adaptive Rendering**: `FormioForm` and `FormioForm.sliver` supporting Material 3, Cupertino, Light/Dark themes, and responsive 12-column layouts.
* **Multi-Step Wizard Engine**: Built-in `FormioWizardStepper` with per-page validation, progress indicators, and smart error auto-scrolling.
* **Zero-Latency Read-Only Viewer**: `FormioSubmissionViewer` capable of rendering raw submission JSON immediately and upgrading seamlessly when a `FormioSchema` arrives.
* **Pure-Dart JSONLogic & Expression Engine**: Safe evaluation of conditional visibility, calculated values, and validation rules without native JS FFI dependencies (100% compatible with Android 15/16 16KB ELF page sizes and WebAssembly).
* **Financial Precision & Bilingual RTL/LTR**: `FormioDecimal` exact `BigInt`-scaled decimal arithmetic (`SAR`, `LYD`, `USD`, `EUR`), automatic Western digits normalization (`0123456789`), UTC-to-timezone boundary formatting, and extensible `FormioLocalizations` (`ar` and `en`).
* **Design-System Extensibility**: `FormioComponentRegistry` for overriding any component type or field key, alongside clean `FormioNetworkAdapter` and `FormioFileAdapter` interfaces.
