// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class ExampleLocalizationsEn extends ExampleLocalizations {
  ExampleLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'formio_flutter Studio';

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
      'Live O(1) reactive form: JSONLogic conditional fields, SAR/LYD exact FormioDecimal VAT math, remote select adapter, DataGrid, file attachment, and SVG signature pad.';

  @override
  String get wizardBanner =>
      'Multi-step Form.io Wizard with per-step validation, progress bar, Western numerals (0123456789), and automatic scroll-to-first-error.';

  @override
  String get customBanner =>
      'Design-System override via FormioComponentRegistry: custom star-rating widget and segmented priority cards using the exact same Form.io JSON schema.';

  @override
  String get viewerBanner =>
      'Zero-Latency FormioSubmissionViewer: toggle between raw Fallback mode (before schema arrives) and Schema-enriched mode, or edit the JSON schema live.';

  @override
  String get showWithSchema => 'Schema-Enriched Mode';

  @override
  String get showRawFallback => 'Zero-Schema Fallback Mode';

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
}
