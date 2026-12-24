# formio_flutter Studio (example)

An interactive, bilingual (`EN` LTR / `AR` RTL) showcase for
[`formio_flutter`](https://pub.dev/packages/formio_flutter). It renders real
Form.io JSON schemas natively on Android, iOS, Web (JS and WebAssembly), macOS,
Windows, and Linux, with no WebView and no native JavaScript engine.

| Enterprise form | Wizard validation | Arabic RTL viewer |
| :---: | :---: | :---: |
| ![Enterprise form](../screenshots/01_enterprise_form.webp) | ![Wizard validation](../screenshots/04_wizard_validation.webp) | ![Arabic RTL viewer](../screenshots/06_viewer_rtl_tafqeet.webp) |

## Run it

```sh
cd example
flutter pub get
flutter run                 # any connected device or emulator
flutter run -d chrome --wasm  # WebAssembly build in the browser
```

The app starts in English. Use the toolbar to switch language (`EN` / `AR`),
light / dark theme, and adaptive / Cupertino visual style at runtime.

## What each tab demonstrates

| Tab | Source | Highlights |
| :--- | :--- | :--- |
| **Enterprise** | [`demo_schemas.dart`](lib/demo_schemas.dart) → `enterpriseSchema` | Virtualized `FormioForm.sliver`, remote `select` through `FormioNetworkAdapter`, JSONLogic conditional field, exact SAR VAT via `calculateValue`, `datagrid`, `file` via `FormioFileAdapter`, vector `signature`, debounced draft auto-save. |
| **Wizard** | `wizardSchema` | Multi-page `display: "wizard"` with progress bar, per-step validation, step chips, and automatic scroll to the first invalid field. |
| **Custom UI** | [`star_rating_field.dart`](lib/star_rating_field.dart) + `customRegistrySchema` | `FormioComponentRegistry.withKeyBuilder` swaps individual fields (custom star rating and segmented priority picker) while keeping validation, conditionals, and `O(1)` state binding. |
| **Viewer & JSON** | [`main.dart`](lib/main.dart) | Zero-latency `FormioSubmissionViewer` (raw fallback vs. schema-enriched mode, option labels, Tafqeet amount-in-words) plus a live JSON playground with multi-line JavaScript, `moment(...)`, and `tafqeet(...)` expressions. |

## Minimal integration

```dart
import 'package:formio_flutter/formio_flutter.dart';
import 'package:material_ui/material_ui.dart';

class InvoiceScreen extends StatelessWidget {
  const InvoiceScreen({required this.schemaJson, super.key});

  final String schemaJson;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FormioForm(
        schema: FormioSchema.fromJsonString(schemaJson),
        timezone: FormioTimezone.asiaRiyadh,
        showDefaultSubmitButton: true,
        onSubmit: (data) => debugPrint('$data'),
      ),
    );
  }
}
```

## Project layout

| File | Purpose |
| :--- | :--- |
| [`lib/main.dart`](lib/main.dart) | Studio shell: lazy tab mounting, locale/theme/style toggles, viewer and playground. |
| [`lib/demo_schemas.dart`](lib/demo_schemas.dart) | Cached bilingual Form.io schemas and sample submission data. |
| [`lib/demo_adapters.dart`](lib/demo_adapters.dart) | `DemoEnvironmentAdapters`: in-memory `FormioNetworkAdapter` and `FormioFileAdapter` with simulated latency. |
| [`lib/star_rating_field.dart`](lib/star_rating_field.dart) | Custom registry widget used by the Custom UI tab. |
| [`lib/l10n/`](lib/l10n/) | ARB localization bundles (`en`, `ar`) for the studio chrome. |
| [`test/widget_test.dart`](test/widget_test.dart) | Widget tests covering boot, language switching, SAR totals, and every tab. |
