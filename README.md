# formio_kit

[![Pub Version](https://img.shields.io/pub/v/formio_kit.svg)](https://pub.dev/packages/formio_kit)
[![CI](https://github.com/najiezzeldien/formio_kit/actions/workflows/ci.yml/badge.svg)](https://github.com/najiezzeldien/formio_kit/actions/workflows/ci.yml)
[![License: Apache-2.0](https://img.shields.io/badge/License-Apache%202.0-teal.svg)](https://opensource.org/licenses/Apache-2.0)
[![Platforms](https://img.shields.io/badge/platforms-Android%20%7C%20iOS%20%7C%20Web%20%7C%20macOS%20%7C%20Windows%20%7C%20Linux-blue)](https://pub.dev/packages/formio_kit)

High-performance, design-system-agnostic **Form.io** dynamic form renderer, multi-step wizard engine, pure-Dart **JSONLogic** & expression evaluator, and zero-latency submission viewer for Flutter.

Originally architected and maintained by **Naji Ezzeldien ([@najiezzeldien](https://github.com/najiezzeldien))**.

| Native enterprise form | Exact SAR VAT math | Wizard validation |
| :---: | :---: | :---: |
| ![Enterprise Form.io form](https://raw.githubusercontent.com/najiezzeldien/formio_kit/main/screenshots/01_enterprise_form.webp) | ![Exact SAR VAT calculation](https://raw.githubusercontent.com/najiezzeldien/formio_kit/main/screenshots/03_exact_sar_vat.webp) | ![Wizard validation](https://raw.githubusercontent.com/najiezzeldien/formio_kit/main/screenshots/04_wizard_validation.webp) |
| **JSONLogic conditionals** | **Custom registry (dark)** | **Arabic RTL viewer + Tafqeet** |
| ![JSONLogic conditional field](https://raw.githubusercontent.com/najiezzeldien/formio_kit/main/screenshots/02_jsonlogic_conditional.webp) | ![Custom component registry in dark mode](https://raw.githubusercontent.com/najiezzeldien/formio_kit/main/screenshots/05_custom_registry_dark.webp) | ![Arabic RTL submission viewer](https://raw.githubusercontent.com/najiezzeldien/formio_kit/main/screenshots/06_viewer_rtl_tafqeet.webp) |

---

## Why `formio_kit`?

| Capability | Legacy Form.io Packages | `formio_kit` |
| :--- | :--- | :--- |
| **Rebuild Complexity** | Full-tree `setState` on every keystroke | **`O(1)` Granular Field Notifiers** (only affected fields rebuild) |
| **Long-Form Memory** | Eager `Column` mounting every widget | **Virtualized `FormioForm.sliver`** (`SliverList.builder`) |
| **Android 15/16 & WebAssembly** | Blocked by native `flutter_js` QuickJS C binaries (`16KB` ELF failures) | **100% Pure Dart/Flutter** across all 6 platforms (`Android`, `iOS`, `Web`, `macOS`, `Windows`, `Linux`) |
| **Monetary Precision** | IEEE-754 `double` rounding drift (`0.1 + 0.2 != 0.3`) | **Exact `BigInt`-backed `FormioDecimal`** (`SAR` ZATCA 2-decimal `awayFromZero`, `LYD` 3-decimal `downwardTruncation`, `USD`, `EUR`) |
| **Design Customization** | Locked into hardcoded Material widgets | **Universal `FormioThemeData` presentation modes** (`anchored`/`bottomSheet` selects, `table`/`cards` grids, `matrix`/`cards` surveys, `dropzone`/`button` files, full `fontFamily` & Dark Mode) + **`FormioComponentRegistry`** |
| **Remote & Cascading Selects** | Eagerly fetches every endpoint at startup | **On-demand `lazyLoad: true`**, cascading `filter` (`{{ data.* }}` / `{{ row.* }}`) + `refreshOn` + `clearOnRefresh`, DataGrid column sharing, and zero-waste `readOnly` hydration |
| **Dependency Footprint** | Forces `dio`, `http`, `file_picker`, `image_picker`, or old `intl ^0.18` | **Zero I/O Bloat & Universal Backend Fit** via `FormioNetworkAdapter`, `FormioFileAdapter`, `FormioDecimalSerialization`, `setFieldErrors` (`422`), `persistent`, async `onSubmit` lock, and `toFormioSubmission()` |
| **Read-Only Submissions** | Blank spinner until remote schema finishes loading | **Zero-Latency `FormioSubmissionViewer`** renders raw JSON immediately and upgrades seamlessly when schema arrives |
| **Bilingual RTL/LTR & Digits** | Partial English-only strings | **Built-in `ar` (RTL) & `en` (LTR)** + automatic Western numerals (`0123456789`) + UTC-to-timezone display boundaries |

---

## Installation

Add `formio_kit` to your `pubspec.yaml`:

```yaml
dependencies:
  formio_kit: ^1.2.0
```

Register `FormioLocalizationsDelegate.delegate` in your `MaterialApp` to unlock automatic `en` / `ar` (and custom locale) translations:

```dart
MaterialApp(
  localizationsDelegates: const [
    FormioLocalizationsDelegate.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  supportedLocales: const [Locale('en'), Locale('ar')],
  home: const MyFormScreen(),
);
```

---

## Quick Start

### 1. Declarative Form Rendering

```dart
import 'package:formio_kit/formio_kit.dart';
import 'package:material_ui/material_ui.dart';

class MyFormScreen extends StatelessWidget {
  const MyFormScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final schema = FormioSchema.fromJsonString('''
    {
      "title": "Invoice Approval",
      "display": "form",
      "components": [
        {
          "type": "textfield",
          "key": "vendorName",
          "label": "Vendor Name",
          "validate": { "required": true, "minLength": 3 }
        },
        {
          "type": "currency",
          "key": "amount",
          "label": "Amount (SAR)",
          "currency": "SAR",
          "defaultValue": "1000.00"
        },
        {
          "type": "currency",
          "key": "vat",
          "label": "VAT (15%)",
          "currency": "SAR",
          "disabled": true,
          "calculateValue": "value = data.amount * 0.15;"
        },
        {
          "type": "button",
          "key": "submit",
          "action": "submit",
          "label": "Approve & Submit"
        }
      ]
    }
    ''');

    return Scaffold(
      appBar: AppBar(title: Text(schema.title)),
      body: FormioForm(
        schema: schema,
        timezone: FormioTimezone.asiaRiyadh,
        onDraftChanged: (draft) {
          // Debounced auto-save hook for local storage.
        },
        onSubmit: (submissionData) {
          debugPrint('Validated payload: $submissionData');
        },
      ),
    );
  }
}
```

### 2. Programmatic Control (`FormioController`) & Virtualized Slivers

For 100+ field enterprise forms inside a `CustomScrollView`, use `FormioForm.sliver` with a dedicated `FormioController`:

```dart
final controller = FormioController(
  schema: schema,
  initialData: {'vendorName': 'Acme Arabia'},
  timezone: FormioTimezone.asiaRiyadh,
);

// Programmatic mutation, validation, and auto-scroll to first invalid field:
controller.patchData({'amount': '2500.00'});
final result = controller.validateAll();
if (result.isValid) {
  final payload = controller.toSubmissionMap();
}

// Always dispose controllers you create:
controller.dispose();
```

```dart
CustomScrollView(
  slivers: [
    const SliverAppBar(title: Text('Enterprise Form'), pinned: true),
    FormioForm.sliver(
      controller: controller,
      onSubmit: (data) => submitToApi(data),
    ),
  ],
);
```

### 3. Custom Design-System Overrides (`FormioComponentRegistry`)

Replace any component `type` globally (e.g., `'select'`, `'datetime'`) or target a specific field `key` (e.g., `'satisfactionRating'`) without losing validation, conditional visibility, or `O(1)` state binding:

```dart
final registry = FormioComponentRegistry.defaults
    .withKeyBuilder('satisfactionRating', (ctx) {
      final current = int.tryParse(ctx.fieldState.value?.toString() ?? '') ?? 0;
      return FormioFieldChrome(
        component: ctx.component,
        errorText: ctx.fieldState.errorText,
        child: Row(
          children: List.generate(5, (index) {
            final star = index + 1;
            return IconButton(
              onPressed: ctx.isReadOnly ? null : () => ctx.onChanged(star),
              icon: Icon(star <= current ? Icons.star : Icons.star_border),
            );
          }),
        ),
      );
    });

FormioForm(
  schema: schema,
  registry: registry,
  onSubmit: handleSave,
);
```

### 4. Zero-Latency Read-Only Submission Viewer (`FormioSubmissionViewer`)

Render historical submission payloads instantly—even while the form schema is still being fetched from your API:

```dart
FormioSubmissionViewer(
  data: submissionMap,
  schema: asyncSchemaOrNull, // Renders immediately when null; upgrades once non-null!
  timezone: FormioTimezone.asiaRiyadh,
  showCurrencyInWords: true, // Optional AR/EN Tafqeet beneath currency amounts
  optionOverrides: {'department': cachedDepartmentOptions},
  fieldFilter: (field) => field.key != 'duplicateHeaderKey',
  headerBuilder: (context) => const MyFinancialSummaryBanner(),
  footerBuilder: (context) => const MyVerificationSection(),
);
```

### 5. Clean Network & File Adapters (Zero Dependency Lock-in)

Plug in `Dio`, `http`, `file_picker`, or any custom enterprise client by implementing `FormioNetworkAdapter` and `FormioFileAdapter`:

```dart
class AppFormioNetworkAdapter implements FormioNetworkAdapter {
  AppFormioNetworkAdapter(this._dio);
  final Dio _dio;

  @override
  Future<Object?> fetchJson({
    required String url,
    required FormioComponentSchema component,
    Map<String, String> headers = const {},
  }) async {
    final response = await _dio.get<Object?>(
      url,
      options: Options(headers: headers),
    );
    return response.data;
  }
}
```

### 6. Exact Financial Math (`FormioDecimal`) & Currency Presets

```dart
final net = FormioDecimal.parse('1250.50');
final vat = net * FormioDecimal.parse('0.15'); // Exact 187.575
final formattedSar = FormioCurrencyPreset.sar.format(vat); // "187.58 SAR" (awayFromZero)

final walletLyd = FormioDecimal.parse('99.9999');
final formattedLyd = FormioCurrencyPreset.lyd.format(walletLyd); // "99.999 LYD" (downwardTruncation)

// Bilingual Arabic & English monetary spelling (Tafqeet):
final wordsAr = FormioTafqeet.format('18868.00', currencyCode: 'SAR', locale: 'ar');
final wordsEn = FormioTafqeet.format('18868.00', currencyCode: 'SAR', locale: 'en');
```

### 7. Multi-Line JavaScript, `moment(...)` & Custom Functions (Pure Dart)

Existing Form.io schemas keep working without a WebView or native JavaScript engine. Scripts run in a bounded, AST-cached pure-Dart interpreter (safe on Android 15/16 16 KB pages, iOS, and WebAssembly):

```json
{
  "type": "number",
  "key": "leaveDays",
  "label": "Leave Days",
  "disabled": true,
  "calculateValue": "var start = moment(data.startDate);\nvar end = moment(data.endDate);\nif (!start.isValid() || !end.isValid() || end.isBefore(start)) {\n  value = 0;\n} else {\n  value = end.diff(start, 'days') + 1 - workingDayGap(data.startDate, data.endDate);\n}"
}
```

Register host helpers once and call them from any `calculateValue`, `customConditional`, or `validate.custom` script:

```dart
FormioForm(
  schema: schema,
  customFunctions: {
    'workingDayGap': (args) => myHolidayCalendar.countHolidays(args[0], args[1]),
  },
  onSubmit: handleSave,
);
```

Array reducers, loops, `Math.*`, `RegExp`, and `tafqeet(...)` are supported too, with exact decimal results:

```js
value = (data.items || []).reduce((sum, row) => sum + row.qty * row.price, 0);
```

### 8. Form.io v5 Conditional Rules

Both the simple form and the Form.io v5 multi-condition form are evaluated identically by `FormioForm` and `FormioSubmissionViewer`:

```json
{
  "type": "textarea",
  "key": "justification",
  "label": "Justification",
  "conditional": {
    "show": true,
    "conjunction": "all",
    "conditions": [
      { "component": "amount", "operator": "greaterThanOrEqual", "value": 5000 },
      { "component": "channels", "operator": "isEqual", "value": "sms" }
    ]
  }
}
```

Supported operators: `isEqual`, `isNotEqual`, `isEmpty`, `isNotEmpty`, `includes`, `notIncludes`, `startsWith`, `endsWith`, `lessThan`, `lessThanOrEqual`, `greaterThan`, `greaterThanOrEqual`, and date comparisons (`isDateEqual`, `dateLessThan`, `dateGreaterThan`, ...). Multi-select arrays and `selectboxes` maps match by membership.

### 9. Universal Design-System Theming & Presentation Modes (`FormioThemeData`)

Adapt `formio_kit` to **any** brand or design system—Material 3, Cupertino, corporate dashboards, or custom enterprise themes—across Light and Dark modes without rewriting widgets:

```dart
final customTheme = FormioThemeData.fromMaterialTheme(Theme.of(context)).copyWith(
  // Custom typography propagated automatically to inputs, chips, viewer,
  // anchored OverlayPortal dropdowns, and modal bottom sheets:
  fontFamily: 'Inter',
  fontFamilyFallback: const ['Cairo'],

  // Component presentation strategies:
  selectPresentation: FormioSelectPresentation.anchored, // Choices.js inline menu or .bottomSheet
  radioLayout: FormioRadioLayout.auto,                   // .auto (honors schema inline), .inline, or .stacked
  dataGridPresentation: FormioDataGridPresentation.adaptive, // .adaptive, .table, or .cards
  surveyPresentation: FormioSurveyPresentation.adaptive,     // .adaptive, .matrix, or .cards
  filePresentation: FormioFilePresentation.dropzone,         // .dropzone or .button

  // Responsive & layout tokens:
  compactBreakpoint: 640.0,
  suppressSubmitButton: false, // Hide embedded submit button when host provides a sticky footer
  inputBorderRadius: 10.0,
  panelBorderRadius: 14.0,

  // Optional gradient panel headers & primary action buttons:
  panelHeaderAccentBorder: const BorderDirectional(
    start: BorderSide(color: Color(0xFF0284C7), width: 4),
  ),
  primaryButtonGradient: const LinearGradient(
    colors: [Color(0xFF0284C7), Color(0xFF0369A1)],
  ),
);

FormioTheme(
  data: customTheme,
  child: FormioForm(
    schema: schema,
    onSubmit: handleSave,
  ),
);
```

### 10. Cascading `lazyLoad` Remote Selects & Zero-Waste `readOnly` Mode

Large forms with dozens of remote `dataSrc: "url"` dropdowns stay instant:
* **`lazyLoad: true`** defers HTTP calls until the user actually opens the dropdown (while immediately showing an inline loading state that transitions seamlessly into searchable options)—unless the field already carries an initial value that needs label resolution.
* **`filter`, `refreshOn`, and `clearOnRefresh`** interpolate `{{ data.* }}` and `{{ row.* }}` tokens, suppress premature calls while parent fields are empty, and automatically invalidate/re-fetch dependent dropdowns when parent values change.
* **`DataGrid` / `EditGrid` remote select columns** share fetched options across rows in `O(1)` memory.
* **`FormioForm(..., readOnly: true)`** renders the full multi-column form layout in read-only mode, skips HTTP requests for empty remote selects, and renders clickable file download tiles via `FormioFileAdapter.openFile`.

```json
{
  "type": "select",
  "key": "team",
  "label": "Sub-Team",
  "dataSrc": "url",
  "lazyLoad": true,
  "refreshOn": "department",
  "clearOnRefresh": true,
  "filter": "dept={{ data.department }}",
  "data": { "url": "https://api.example.com/teams" },
  "valueProperty": "id",
  "template": "{{ item.name }}"
}
```

### 11. Form.io Dynamic `logic` Rules, Calendar Textfields & Duplicate-Key Safety

`formio_kit` handles real-world schemas exported directly from Form.io Designer without manual JSON cleanup:
* **Dynamic `logic` rules**: evaluates `javascript`, `simple`, and `json` triggers with `property` actions (`hidden`, `disabled`, `validate.required`) and `value` actions, alongside `customDefaultValue` (such as `value = new Date()`).
* **Flatpickr calendar textfields & HTML icon affixes**: `textfield` components configured with `"widget": { "type": "calendar" }` automatically open date/time pickers while preserving date-only (`yyyy-MM-dd`) values, and embedded FontAwesome/Bootstrap HTML tags in `prefix`/`suffix` (such as `<i class="fa fa-calendar"></i>`) are cleanly converted into native Material icons.
* **Per-node isolation for duplicate `component.key`s**: schemas that bind multiple visible inputs, conditional branches, or layout panels (`panel`, `columns`, `table`) to the same `key` render with zero `GlobalKey` or `FocusNode` collisions while keeping shared submission values synchronized in `O(1)` (`controller.nodeListenable(component)`).

### 12. Universal Backend & REST API Integration (`FastAPI`, `ASP.NET`, `Laravel 422`, `Go`, `Firestore`, `Form.io Server`)

`formio_kit` adapts cleanly to every backend contract without forcing an HTTP client:

* **Decimal JSON serialization (`FormioDecimalSerialization`)**:
  * `exactString` *(default)*: emits 53-bit safe integers as `int` and fractional/currency values as exact base-10 strings (`"1250.50"`) with zero float drift.
  * `numbersOnly`: FinTech-safe hybrid emitting `number` fields as JSON `num` (`int` / `double`) while keeping `currency` fields as exact base-10 strings.
  * `jsonNumber`: emits both `number` and `currency` fields (including cells inside `datagrid` / `editgrid` rows) as JSON `num` for strict numeric schemas (`Pydantic float`, `Go float64`, `System.Text.Json`, `Firestore` numeric queries), keeping integers above `2^53 - 1` as exact strings on Web/WASM.
* **Async `onSubmit` double-submit lock & `HTTP 422 / 400` server error injection**:
  * Returning a `Future` from `onSubmit` (or calling `controller.submit(...)`) automatically sets `controller.isSubmitting` (`isSubmittingListenable`), renders an inline loading spinner on the submit button (standard and Wizard), blocks duplicate taps, and always unlocks inside `try / finally`.
  * `controller.setFieldErrors(errors)` maps backend field errors (`'workEmail'`, `'data.workEmail'`, or `'lineItems[0].unitPrice'`) directly under the matching inputs and smoothly scrolls (and switches Wizard steps) to the first invalid field.
* **Form.io `persistent` (`false` / `'client-only'`), `PATCH` `includeNulls`, and official Form.io Server envelope**:
  * Fields marked `"persistent": false` or `"persistent": "client-only"` (such as `confirmPassword`) remain available to live `JSONLogic` and `validate.custom` rules while automatically omitted from outbound `toSubmissionMap()` payloads.
  * Pass `includeNulls: true` for `PATCH` / `PUT` null-clearing, `excludeKeys` (including `'gridKey.columnKey'`), or `valueTransformer`, or call `controller.toFormioSubmission(state: 'submitted', metadata: ...)` for `{ "data": {...}, "state": "submitted", "metadata": {...} }` endpoints.

```dart
FormioForm(
  controller: controller,
  // Async Future automatically locks the submit button & shows a spinner:
  onSubmit: (data) async {
    try {
      final payload = controller.toSubmissionMap(
        decimalSerialization: FormioDecimalSerialization.numbersOnly,
        includeNulls: false,
        excludeKeys: const {'internalDraftTag'},
      );
      await api.post('/v1/purchase-orders', data: payload);
    } on ApiValidationException catch (e) {
      // Highlights offending fields & scrolls/jumps Wizard to the first error:
      controller.setFieldErrors(e.fieldErrors); // e.g. {'data.workEmail': 'Already registered'}
    }
  },
);

// Or build the official Form.io REST Server submission envelope:
final envelope = controller.toFormioSubmission(
  state: 'submitted',
  metadata: {'timezone': 'Asia/Riyadh', 'client': 'flutter'},
);
```

---

## Supported Form.io Components & Features

* **Text, Calendar & Masked Inputs**: `textfield` (including `"widget": { "type": "calendar" }` and HTML icon `prefix`/`suffix` extraction), `textarea`, `email`, `url`, `password` (with visibility toggle), `phoneNumber`, `tags`, `hidden`.
* **Exact Numeric & Financial**: `number`, `currency` (`SAR`, `LYD`, `USD`, `EUR`, and custom ISO 4217 codes via `FormioDecimal`), plus deterministic `ar`/`en` monetary spelling (`FormioTafqeet` / `tafqeet(...)`).
* **Selection & Cascading Async Remote Data**: `select` (single, `multiple`, `Choices.js`-style anchored `OverlayPortal` dropdown or modal bottom sheet, `lazyLoad: true`, `filter`, `refreshOn`, `clearOnRefresh`, `values`, `json`, and `url` via `FormioNetworkAdapter` with sub-millisecond `{{ item.prop }}` compilation), `radio` (`inline` & `stacked`), `selectboxes`, `checkbox`, `switch` (Adaptive Material 3 / Cupertino).
* **Dates & Timezones**: `datetime`, `day`, `time` (stored in ISO-8601 UTC or pure `yyyy-MM-dd`; displayed in `Asia/Riyadh`, `Africa/Tripoli`, `UTC`, or device local timezone using Western numerals `0123456789` while preserving naive wall-clock timestamps).
* **Rich Media & Signatures**: `signature` (zero-dependency vector SVG pad with `RepaintBoundary` isolation), `file` (`dropzone` & `button` presentations, legacy URL/map normalization, clickable read-only download tiles via `FormioFileAdapter`).
* **Repeating & Matrix Data**: `datagrid` (`adaptive`, `table`, `cards`, including column-shared remote selects), `editgrid`, `survey` (`adaptive`, `matrix`, `cards`).
* **Structural & Multi-Step Layouts**: Multi-page `wizard` (`FormioWizardStepper`), `panel`, `fieldset`, `well`, responsive 12-unit `columns`, `tabs`, `table`, `container`, `htmlelement`, `content`, `button` (`submit`, `reset`, `event` with optional `primaryButtonGradient`), and `FormioSkeleton`.
* **Logic, Multi-Line JS, `moment(...)` & Validation**: Pure-Dart `JsonLogicEvaluator` (including `reduce` and `_round`), Form.io dynamic `logic` triggers & property/value actions, `customDefaultValue`, AST-cached bounded `FormioExpressionEvaluator` (`if`/`else`, `for`/`while`, closures, `Array.reduce`/`map`/`filter`, `moment(...).diff/add/format`, `new Date(...)` comparisons & arithmetic, `Math.*`, `RegExp`, `tafqeet(...)`, and host-registered `customFunctions`), simple `when`/`eq` and Form.io v5 `conjunction` + `conditions[]` visibility rules, per-node duplicate-key isolation, `clearOnHide`, `persistent` (`true` / `false` / `'client-only'`), `setFieldErrors` (`HTTP 422 / 400`), `FormioDecimalSerialization`, async `onSubmit` double-submit lock, `toFormioSubmission()`, and runtime `FormioSchema.localize(dictionary)`.

---

## Running the Interactive Studio Example

An interactive bilingual (`AR` RTL / `EN` LTR) studio app is included under [`example/`](example/). It covers the enterprise form, multi-step wizard, custom component registry, and the read-only viewer with a live JSON playground:

```sh
cd example
flutter run
```

See [`example/README.md`](example/README.md) for a tour of each tab.

---

## Contributing

Community contributions are welcome! Please read [CONTRIBUTING.md](CONTRIBUTING.md) and [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md) before submitting a Pull Request to [`github.com/najiezzeldien/formio_kit`](https://github.com/najiezzeldien/formio_kit).

## License & Attribution

Copyright 2026 **Naji Ezzeldien** (`@najiezzeldien`).

Licensed under the **Apache License, Version 2.0** — free for commercial and open-source use while preserving author copyright and [`NOTICE`](NOTICE) attribution. See [LICENSE](LICENSE) for full terms.
