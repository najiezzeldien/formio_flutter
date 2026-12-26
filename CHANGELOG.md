# Changelog

All notable changes to `formio_kit` are documented in this file.

## 1.0.7

* **Read-only remote select zero-waste hydration (`FormioController`):** skipped unnecessary HTTP requests for unset `dataSrc: "url"` select components when `readOnly` is `true` while eagerly hydrating any pre-populated select value (including `lazyLoad: true` fields) so read-only forms render full option labels with minimal network traffic.
* **Read-only & legacy file attachment polish (`FormioFileComponent`, `FormioFileData`):** normalized legacy file maps (`path`, `filePath`, `source`, `fileName`, `displayName`, query-safe server `$$` timestamp prefixes) and plain URL/JSON string payloads, suppressed misleading `0 B` subtitles when file byte size is omitted, added a trailing download/open indicator on clickable read-only file tiles, and rendered a clean read-only empty placeholder when no files are attached.
* **Exact multi-pass calculated-field fallback in `FormioSubmissionViewer`:** promoted `number` and `currency` fields (at root level and inside `datagrid`/`editgrid` rows) to `FormioDecimal` and resolved omitted/null `calculateValue` expressions across up to 3 passes so chained totals (`subtotal -> vat -> grandTotal`) add numerically without string concatenation.
* **Overlay lifecycle & single-declaration modularization:** avoided calling `OverlayPortalController.hide()` during `State.dispose()` when unmounting an open anchored `select`, and modularized `FormioRadioLayout`, `FormioSelectPresentation`, `FormioDataGridPresentation`, `FormioSurveyPresentation`, `FormioFilePresentation`, `FormioStyleScope`, and `FormioPrimaryActionButton` into dedicated single-declaration files re-exported by `formio_kit.dart`.

## 1.0.6

* **On-demand `lazyLoad` & cascading `filter` / `refreshOn` remote selects (`FormioController`, `FormioComponentSchema`, `FormioChoiceComponent`):** deferred `dataSrc: "url"` HTTP requests for `lazyLoad: true` selects until the user opens the dropdown (unless an initial value requires label hydration), interpolated `{{ data.* }}` and `{{ row.* }}` tokens in `filter` and `data.url`, suppressed premature requests when dependent parent filter tokens are unset, and automatically invalidated or re-fetched dependent selects (honoring `clearOnRefresh`) whenever `refreshOn` or filter dependency fields change.
* **Live-populating select overlays & `DataGrid` remote select columns:** opening a `lazyLoad: true` or in-flight remote `select` displays an inline loading indicator inside the anchored dropdown or modal bottom sheet and transitions directly into the searchable option list on completion; `datagrid` and `editgrid` columns configured with `dataSrc: "url"` now hydrate and share remote options across rows without polluting root submission keys.
* **Sub-millisecond option template compilation (`FormioController`, `FormioExpressionEvaluator`):** cached static template regexes, pre-stripped HTML wrappers once per response, and fast-pathed `{{ item.Field }}` lookups so 1,000+ remote options parse in `O(N)` sub-millisecond time without per-row regex recompilation.

## 1.0.5

* **HTML icon affix extraction & width protection (`FormioComponentSchema`, `FormioThemeData`):** stripped embedded HTML icon tags (such as `<i ref="icon" class="fa fa-calendar"></i>`) from `prefix` and `suffix` into `prefixIconName` and `suffixIconName`, rendering compact semantic Material icons via `buildInputDecoration` and capping text affixes so adornment strings never crush or hide input values.
* **Calendar-widget `textfield` support & date-only formatting (`FormioDateTimeComponent`):** routed `textfield` components configured with `"widget": { "type": "calendar" }` through `FormioDateTimeComponent` (`usesCalendarPicker`) and preserved pure date-only strings (`yyyy-MM-dd`) without appending synthetic midnight timestamps.
* **Multi-line wrapping for read-only text fields (`FormioTextComponent`):** allowed disabled/read-only single-line text fields to wrap up to 3 lines so long prefilled strings (such as department or organization names) display in full without mid-word clipping.
* **Form.io unset sentinel normalization:** normalized Form.io Builder unset defaults (`"00/00/0000"` on date/day fields, `"null"` on selects, and `0` on `dataSrc: "url"` selects without a `0` option) to `null`, and removed the synthetic `'0'` fallback placeholder from unset `number` inputs that omit `placeholder`.

## 1.0.4

* **Universal design-system theming & presentation modes (`FormioThemeData`):** added configurable presentation enums (`FormioRadioLayout`, `FormioSelectPresentation`, `FormioDataGridPresentation`, `FormioSurveyPresentation`, `FormioFilePresentation`) and visual tokens for panel header bars (`panelHeaderGradient`, `panelHeaderBackgroundColor`, `panelHeaderAccentBorder`, `panelBoxShadow`), table headers & gridlines (`tableHeaderGradient`, `tableHeaderBackgroundColor`, `tableBorderColor`, `dataGridMinColumnWidth`), primary gradient buttons (`primaryButtonGradient`, `primaryButtonBoxShadow`), file dropzones (`dropzoneBackgroundColor`, `dropzoneBorderColor`, `dropzoneAccentColor`), focus rings (`showFocusRing`, `focusedBorderColor`, `focusedBorderWidth`), responsive `compactBreakpoint`, `suppressSubmitButton`, and `signatureInkColor`.
* **First-class font propagation (`fontFamily` & `fontFamilyFallback`):** added `FormioStyleScope` and typography tokens (`panelTitleTextStyle`, `optionTextStyle`, `tableHeaderTextStyle`, `buttonTextStyle`, `viewerLabelTextStyle`, `viewerValueTextStyle`) so custom fonts configured either on `FormioThemeData` or on the host `MaterialApp` propagate uniformly across labels, inputs, `Text.rich` checkboxes, wizard step chips, `FormioSubmissionViewer`, detached `OverlayPortal` dropdowns, and modal bottom sheets.
* **Complete Dark Mode contrast safety:** replaced all light-only fallback surfaces in `select`, `datetime`, `radio`, `datagrid`, `survey`, `file`, and `signature` components with brightness-aware `resolve*` tokens.
* **Idle-scheduler post-frame resource retirement:** called `SchedulerBinding.ensureVisualUpdate()` after `addPostFrameCallback` in `FormioController` so retired `ValueNotifier` and `FocusNode` instances from programmatic `updateSchema()` or `reset()` calls are disposed immediately on the next frame even when the engine is in `SchedulerPhase.idle`.

## 1.0.3

* **Form.io `logic` engine, `customDefaultValue`, and JS `Date` math parity:** added runtime evaluation of Form.io `logic` triggers (`javascript`, `simple`, `json`) and actions (`property: hidden / disabled / validate.required`, `value`), allowing initially `hidden: true` fields (such as return-date pickers revealed after picking a start date) to show, hide, and validate dynamically. Added `customDefaultValue` evaluation (`value = new Date()`), JS `Date` relational comparisons (`new Date(a) < new Date(b)`) and epoch arithmetic (`dateB - dateA`), and JSONLogic `reduce` and `_round` operators.
* **Validation & schema parsing fixes:** ignored blank `"validate": { "json": "" }` strings emitted by Form.io Designer so selecting dropdown or radio options never triggers false pattern errors; resolved `panel` titles from `title` instead of generic `'Panel'` labels; suppressed generic `'Table'` / `'Data Grid'` titles; and prevented default `timePicker` metadata blocks from forcing clock pickers on date-only `datetime` fields.
* **`Choices.js`-style inline anchored dropdowns & RTL input polish:** upgraded `select` fields to an anchored `OverlayPortal` + `LayerLink` dropdown card attached directly below/above the input with focus ring, one-tap clear (`×`), removable multi-select chips, inline search bar, and `O(1)` fixed-extent virtualized scrolling (`itemExtent: 44`). Added horizontal `inline: true` `radio` layout, input-group calendar/clock addon badges, crisp `disabledFillColor`/`disabledTextStyle` tokens (avoiding washed-out 38% disabled text), and right-aligned Western numerals in RTL layouts.

## 1.0.2

* **Per-node widget identity & shared-key synchronization:** decoupled widget-tree node identity (`nodeListenable`, `nodeStateOf`, `anchorKeyForComponent`, `focusNodeForComponent`, `scrollToComponent`, `ensureComponentVisible`) from shared `submission.data[key]` binding in `FormioController` and `FormioForm`. Enterprise Form.io schemas that reuse the same `key` across multiple visible inputs, summary headers, conditional branches, or default layout containers (`panel`, `columns`, `table`, `fieldset`, `well`) now render with zero `GlobalKey`, `FocusNode`, or parent-visibility collisions while keeping two-way values synchronized in `O(1)`.
* **Smart conditional `clearOnHide` & exact error reveal:** `toSubmissionMap()` preserves shared-key values whenever at least one bound input node remains visible, `FormioValidationResult.firstInvalidComponent` identifies the exact failing schema node so lazy `ListView`/`SliverList` scrolling and multi-step wizards jump directly to the visible invalid widget instance, and identical remote `select` endpoints (`dataSrc: 'url'`) deduplicate concurrent hydration fetches.
* **Leak-free schema transitions & read-only deduplication:** `updateSchema` and `reset` preserve active notifiers/focus nodes across relocalization via structural path matching while retiring removed resources safely post-frame, and `FormioSubmissionViewer` deduplicates repeated visible schema keys (`deduplicateKeys = true`).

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
