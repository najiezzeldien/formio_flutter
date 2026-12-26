# Changelog

All notable changes to `formio_kit` are documented in this file.

## 1.2.0

### Universal backend & REST API submission engine

* **Configurable decimal JSON serialization (`FormioDecimalSerialization`):** added `exactString` (default, 100% backward compatible), `numbersOnly` (FinTech-safe hybrid emitting `number` fields as JSON `num` while keeping `currency` fields as exact base-10 strings), and `jsonNumber` (emitting both `number` and `currency` fields as JSON `num` for strict `FastAPI`/`Pydantic`, `Go`, `ASP.NET`, `Firestore`, and Form.io Server contracts while protecting `>53`-bit integers as exact strings on Web/WASM), applied recursively across top-level fields and `datagrid`/`editgrid` rows (`FormioDecimal.toJsonNumber()`, `FormioController.decimalSerialization`, `FormioForm.decimalSerialization`).
* **Server-side validation error injection (`HTTP 422 / 400`):** added `FormioController.setFieldErrors`, `setFieldError`, and `clearErrors` with automatic normalization of `'data.<key>'` prefixes and nested grid row paths (`'lineItems[0].price'` / `'lineItems.0.price'`), multi-node duplicate-key synchronization, automatic error clearing on user edit, and smooth scroll-to-first-error across virtualized slivers and multi-step Wizards.
* **Form.io `persistent` policy & `PATCH`/`PUT` payload controls (`FormioPersistenceMode`):** parsed component `"persistent"` (`true`, `false`, `"client-only"`) into `FormioComponentSchema.persistence` — keeping client-only fields (such as `confirmPassword` or UI filter toggles) active in live `JSONLogic`, `calculateValue`, `validate.custom`, remote filter templates, and `updateSchema` locale switches while omitting them from outbound `toSubmissionMap()` payloads unless `includeNonPersistent: true`. Added `includeNulls: true`, `excludeKeys` (supporting dotted grid cell paths), and `valueTransformer` to `toSubmissionMap()`.
* **Asynchronous `onSubmit` & double-submit protection (`FormioSubmitCallback`):** widened `FormioForm.onSubmit` to `FutureOr<void> Function(Map<String, Object?>)` (100% source-compatible with synchronous callbacks), added `FormioController.isSubmitting`, `isSubmittingListenable`, and `submit(...)` guarded by `try / finally`, and wired `FormioPrimaryActionButton.isLoading` across standard forms, gradient enterprise buttons, and `FormioWizardStepper` to prevent duplicate API submissions and display an inline progress spinner while a `Future` is in flight.
* **Official Form.io REST Server envelope (`toFormioSubmission`) & viewer parity:** added `FormioController.toFormioSubmission({state = 'submitted', metadata, ...})` producing standard `{ "data": {...}, "state": "submitted", "metadata": {...} }` payloads, and upgraded `FormioSubmissionViewer` to automatically unwrap Form.io submission envelopes and evaluate dynamic Form.io `logic` visibility rules on initially hidden fields.
* **Tab-aware error reveal & state retention (`tabs`):** persisted `tabs` selection across virtualized scrolling and runtime `updateSchema` localization via `FormioController.tabIndexListenable` / `setTabIndex`, automatically switching to the tab containing an invalid or `422` server-flagged field during `validateAll()` and `setFieldErrors()`.

## 1.1.0

### Design-system theming, presentation modes & font propagation

* **Universal design-system theming & presentation modes (`FormioThemeData`):** added configurable single-declaration presentation enums (`FormioRadioLayout`, `FormioSelectPresentation`, `FormioDataGridPresentation`, `FormioSurveyPresentation`, `FormioFilePresentation`), `FormioPrimaryActionButton`, and visual tokens for panel header bars (`panelHeaderGradient`, `panelHeaderBackgroundColor`, `panelHeaderAccentBorder`, `panelBoxShadow`), table headers & gridlines (`tableHeaderGradient`, `tableHeaderBackgroundColor`, `tableBorderColor`, `dataGridMinColumnWidth`), primary gradient buttons (`primaryButtonGradient`, `primaryButtonBoxShadow`), file dropzones (`dropzoneBackgroundColor`, `dropzoneBorderColor`, `dropzoneAccentColor`), focus rings (`showFocusRing`, `focusedBorderColor`, `focusedBorderWidth`), responsive `compactBreakpoint`, `suppressSubmitButton`, and `signatureInkColor`.
* **First-class font propagation (`fontFamily` & `fontFamilyFallback`):** added `FormioStyleScope` and typography tokens (`panelTitleTextStyle`, `optionTextStyle`, `tableHeaderTextStyle`, `buttonTextStyle`, `viewerLabelTextStyle`, `viewerValueTextStyle`) so custom fonts configured either on `FormioThemeData` or on the host `MaterialApp` propagate uniformly across labels, inputs, `Text.rich` checkboxes, wizard step chips, `FormioSubmissionViewer`, detached `OverlayPortal` dropdowns, and modal bottom sheets.
* **Complete Dark Mode contrast safety:** replaced all light-only fallback surfaces in `select`, `datetime`, `radio`, `datagrid`, `survey`, `file`, and `signature` components with brightness-aware `resolve*` tokens.

### Remote & cascading selects, read-only hydration & attachments

* **On-demand `lazyLoad` & cascading `filter` / `refreshOn` remote selects (`FormioController`, `FormioComponentSchema`, `FormioChoiceComponent`):** deferred `dataSrc: "url"` HTTP requests for `lazyLoad: true` selects until the user opens the dropdown (unless an initial value requires label hydration), interpolated `{{ data.* }}` and `{{ row.* }}` tokens in `filter` and `data.url`, suppressed premature requests when dependent parent filter tokens are unset, and automatically invalidated or re-fetched dependent selects (honoring `clearOnRefresh`) whenever `refreshOn` or filter dependency fields change.
* **`Choices.js`-style inline anchored dropdowns & `DataGrid` remote columns:** upgraded `select` fields to an anchored `OverlayPortal` + `LayerLink` dropdown card attached directly below/above the input with focus ring, one-tap clear (`×`), removable multi-select chips, inline search bar, live loading-to-options transition, safe unmount lifecycle, and `O(1)` fixed-extent virtualized scrolling (`itemExtent: 44`), plus sub-millisecond `{{ item.Field }}` template compilation and shared `dataSrc: "url"` column hydration inside `datagrid`/`editgrid`.
* **Read-only remote select zero-waste hydration:** skipped unnecessary HTTP requests for unset `dataSrc: "url"` select components when `readOnly` is `true` while eagerly hydrating pre-populated values.
* **Read-only & legacy file attachment polish (`FormioFileComponent`, `FormioFileData`):** normalized legacy file maps (`path`, `filePath`, `source`, `fileName`, `displayName`, query-safe server `$$` timestamp prefixes) and plain URL/JSON string payloads, suppressed misleading `0 B` subtitles when file byte size is omitted, added a trailing download/open indicator on clickable read-only file tiles, and rendered a clean read-only empty placeholder when no files are attached.

### Per-node identity, Form.io `logic` rules & Designer parity

* **Per-node widget identity & shared-key synchronization:** decoupled widget-tree node identity (`nodeListenable`, `nodeStateOf`, `anchorKeyForComponent`, `focusNodeForComponent`, `scrollToComponent`, `ensureComponentVisible`, `FormioValidationResult.firstInvalidComponent`) from shared `submission.data[key]` binding so schemas reusing the same `key` across multiple visible inputs, conditional branches, or layout containers (`panel`, `columns`, `table`, `fieldset`, `well`) render with zero `GlobalKey` or `FocusNode` collisions, preserve values under `clearOnHide` while any bound node remains visible, deduplicate read-only viewer keys (`deduplicateKeys = true`), and retire replaced resources immediately post-frame (`SchedulerBinding.ensureVisualUpdate()`).
* **Form.io `logic` engine, `customDefaultValue`, and JS `Date` math parity:** added runtime evaluation of Form.io `logic` triggers (`javascript`, `simple`, `json`) and actions (`property: hidden / disabled / validate.required`, `value`), `customDefaultValue` (`value = new Date()`), JS `Date` relational comparisons and epoch arithmetic, and JSONLogic `reduce` and `_round` operators.
* **Calendar `textfield`s, HTML icon affixes, and unset sentinel cleanup:** routed `textfield`s configured with `"widget": { "type": "calendar" }` through `FormioDateTimeComponent` while preserving pure `yyyy-MM-dd` dates; extracted embedded FontAwesome/Bootstrap HTML icon tags from `prefix`/`suffix` into native Material icons; wrapped long read-only text values up to 3 lines; ignored blank `"validate": { "json": "" }` strings; normalized `"00/00/0000"`, `"null"`, and unset remote `0` sentinels; and added exact 3-pass `FormioDecimal` calculated-field fallback in `FormioSubmissionViewer`.

## 1.0.1

* **Repository & metadata:** updated canonical GitHub repository, homepage, issue tracker, and security advisory URLs to `https://github.com/najiezzeldien/formio_kit`.
* **Example & screenshots:** unified native runner identifiers across Android, iOS, macOS, Windows, and Linux under `formio_kit_example` and refreshed Studio screenshots to display `formio_kit Studio`.

## 1.0.0

Initial stable release of `formio_kit`, architected by Naji Ezzeldien (`najiezzeldien`).

### Rendering & state

* **O(1) granular reactive engine:** `FormioController` keeps one `ValueNotifier<FormioFieldState>` per field, so a keystroke rebuilds only the edited field and its calculated/conditional dependents.
* **Virtualized & adaptive rendering:** `FormioForm` and `FormioForm.sliver` (`SliverList.builder`) with Material 3, adaptive Cupertino controls, light/dark themes, and responsive 12-column `columns`.
* **Multi-step wizard:** `FormioWizardStepper` with progress bar, wrapping step chips (mouse/desktop friendly), per-page validation, and `updateSchema` that preserves the active step.
* **Reveal-first-error:** submit and wizard validation scroll to the first invalid field even when it is not mounted yet (lazy lists) or lives on an earlier wizard page.
* **Component coverage:** text family (`textfield`, `textarea`, `email`, `url`, `password`, `phoneNumber`, `tags`, `hidden`), `number`, `currency`, `select` (static, JSON, and remote URL), `radio`, `selectboxes`, `checkbox`, `switch`, `datetime`, `day`, `time`, `signature`, `file`, `datagrid`, `editgrid`, `survey`, and layouts (`panel`, `fieldset`, `well`, `columns`, `tabs`, `table`, `container`, `htmlelement`, `content`, `button`).

### Logic engine (100% pure Dart, WASM-ready)

* **JSONLogic evaluator** for conditional visibility, calculated values, and validation rules.
* **Bounded JavaScript interpreter** for `calculateValue`, `customConditional`, and `validate.custom`: multi-line `if`/`else`, `for`/`for..of`/`for..in`/`while`/`do..while`, closures and arrow functions, template literals, optional chaining, `Array.reduce`/`map`/`filter`/`find`/`some`/`every`, `String`, `Math`, `Number`, `Object`, `JSON`, and `RegExp` literals. Programs are AST-cached and run under a step budget, so runaway scripts can never freeze the UI isolate.
* **`moment(...)` and `new Date(...)`** date math: `.diff`, `.add`, `.subtract`, `.startOf`, `.endOf`, `.isBefore`, `.isAfter`, `.isSame`, `.format`, `.isValid` (including .NET `{Year: 1, Month: 1, Day: 1}` placeholders).
* **`customFunctions`** (`FormioCustomFunction`) on `FormioForm`, `FormioController`, `FormioExpressionEvaluator` (also usable by `FormioValidator` through its `expressionEvaluator`), and `FormioSubmissionViewer` expose host helpers to schemas.
* **Unified conditionals:** `FormioConditionalRule.isVisible` powers both the form and the viewer, supporting legacy `when`/`eq` (multi-select arrays, `selectboxes` maps, booleans, numbers) and Form.io v5 `conjunction` + `conditions[]` (`isEqual`, `isNotEqual`, `isEmpty`, `isNotEmpty`, `includes`, `notIncludes`, `startsWith`, `endsWith`, numeric and date comparisons). Hidden panels cascade visibility to their children for validation and `clearOnHide`.

### Financial precision

* **`FormioDecimal`:** exact `BigInt`-scaled base-10 arithmetic; JavaScript expressions keep intermediate results decimal (`a * b + c * d`, `reduce`, `+=`) and `number`/`currency` values add numerically.
* **Currency presets:** `SAR` (2 decimals, ZATCA `awayFromZero`), `LYD` (3 decimals, `downwardTruncation`), `USD`, `EUR`, and custom codes; calculated currency values are quantized so stored values equal displayed values.
* **`FormioTafqeet`:** deterministic Arabic/English amount-in-words (also `tafqeet(...)` inside expressions).
* **Web-safe numbers:** integers are exposed as `int` only when exactly representable on every platform (`toSafeInt` / `toJsonValue`); larger values stay exact strings.

### Read-only viewer

* **Zero-latency `FormioSubmissionViewer`:** renders raw submission JSON immediately and upgrades when the schema arrives.
* **Viewer options:** `respectConditionals`, empty-`datagrid` suppression, `optionOverrides` for remote selects, file names, `showCurrencyInWords`, `fieldFilter`, `fieldRowBuilder`, `headerBuilder`, and `footerBuilder`.
* **Timestamps:** `FormioTimezone.formatIsoString` converts `Z`/`+03:00` instants to the display timezone and preserves naive server wall-clock values.

### Localization, RTL & accessibility

* Built-in `en` and `ar` `FormioLocalizations`, runtime `FormioSchema.localize(dictionary)`, and Western digits (`0123456789`) everywhere.
* Bidi-safe RTL: Latin values render as LTR runs in the viewer, phone/email/URL/password inputs type LTR, and Latin affixes keep `+966 5…` / `1250.50 SAR` order.
* Always-visible `prefix`/`suffix` adornments, autofill hints, keyboard dismissal on outside taps and scroll, screen-reader labels for the signature pad.

### Platforms

* **iOS:** adaptive Cupertino date/time wheels with localized actions.
* **Desktop & web:** pointer-friendly pickers, wrapping wizard/tab chips, precise signature cursor.
* **Android 15/16:** no native code or FFI, so there are no 16 KB ELF page-size issues.
* **Signature pad:** claims the gesture arena immediately (no accidental scrolling) and repaints through a `RepaintBoundary`.

### Extensibility & hardening

* **`FormioComponentRegistry`:** override any component by `type` or field `key` without losing validation, conditionals, or state binding.
* **Adapters:** `FormioNetworkAdapter` and `FormioFileAdapter` keep the package free of HTTP and file-picker dependencies; stale remote option responses are discarded.
* **Safety:** malformed rules fall back safely instead of crashing; pathological exponents such as `1e999999999` are rejected; regex patterns are cached; owned controllers and focus nodes are disposed deterministically.
* **Example:** an interactive bilingual studio app runs on all six platforms.
