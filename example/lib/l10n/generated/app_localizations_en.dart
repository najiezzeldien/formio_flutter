// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class ExampleLocalizationsEn extends ExampleLocalizations {
  ExampleLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'formio_kit Studio';

  @override
  String get tabEnterprise => 'Enterprise';

  @override
  String get tabWizard => 'Wizard';

  @override
  String get tabCustom => 'Custom UI';

  @override
  String get tabViewer => 'Viewer & JSON';

  @override
  String get toggleLanguageTooltip => 'Switch language (AR / EN)';

  @override
  String get toggleThemeTooltip => 'Switch Light / Dark theme';

  @override
  String get toggleVisualStyleTooltip => 'Toggle Adaptive / Cupertino style';

  @override
  String get enterpriseBanner =>
      'Live O(1) reactive form: JSONLogic & Form.io logic rules, cascading lazyLoad remote selects, calendar textfields, exact FormioDecimal SAR VAT, DataGrid, files, and SVG signature.';

  @override
  String get wizardBanner =>
      'Multi-step Form.io Wizard with per-step validation, SAR & 3-decimal LYD presets, survey matrix, Western numerals (0123456789), and automatic scroll-to-first-error.';

  @override
  String get customBanner =>
      'Universal Design-System tokens (FormioThemeData) + FormioComponentRegistry: switch dropdown, radio, DataGrid, file, and gradient panel styles live.';

  @override
  String get viewerBanner =>
      'Zero-Latency FormioSubmissionViewer: toggle between raw Fallback mode and Schema-enriched mode (with calculated-field fallback & Tafqeet), or edit JSON live.';

  @override
  String get modeEditable => 'Editable form';

  @override
  String get modeReadOnly => 'Read-only preview';

  @override
  String get styleSelectAnchored => 'Anchored select';

  @override
  String get styleSelectSheet => 'Bottom-sheet select';

  @override
  String get styleGridTable => 'Table grid';

  @override
  String get styleGridCards => 'Card grid';

  @override
  String get stylePresetDefault => 'M3 Default';

  @override
  String get stylePresetGradient => 'Gradient Enterprise';

  @override
  String get styleFileDropzone => 'Dropzone file';

  @override
  String get styleFileButton => 'Button file';

  @override
  String get showWithSchema => 'With schema';

  @override
  String get showRawFallback => 'Raw data';

  @override
  String get editLiveSchema => 'Live JSON Schema Playground';

  @override
  String get applySchemaButton => 'Render JSON Schema';

  @override
  String get invalidJsonMessage => 'Invalid JSON schema syntax.';

  @override
  String get submissionDialogTitle => 'Validated Submission Payload';

  @override
  String get closeButton => 'Close';

  @override
  String draftSavedToast(String count) {
    return 'Auto-saved draft ($count fields)';
  }

  @override
  String validationFailedToast(String count) {
    return 'Please fix $count highlighted field(s).';
  }

  @override
  String sampleFilePicked(String fileName) {
    return 'Previewing $fileName';
  }

  @override
  String get decimalExactString => 'Decimals: String';

  @override
  String get decimalNumbersOnly => 'Decimals: Numbers Only';

  @override
  String get decimalJsonNumber => 'Decimals: JSON num';

  @override
  String get envelopeRawData => 'Payload: data';

  @override
  String get envelopeFormioServer => 'Payload: Form.io Envelope';

  @override
  String get patchIncludeNulls => 'PATCH: includeNulls';

  @override
  String get simulate422Chip => 'Simulate HTTP 422';

  @override
  String get simulated422EmailError =>
      'Server 422: Work email is already registered to another cost center.';
}
