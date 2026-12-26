import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of ExampleLocalizations
/// returned by `ExampleLocalizations.of(context)`.
///
/// Applications need to include `ExampleLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: ExampleLocalizations.localizationsDelegates,
///   supportedLocales: ExampleLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the ExampleLocalizations.supportedLocales
/// property.
abstract class ExampleLocalizations {
  ExampleLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static ExampleLocalizations? of(BuildContext context) {
    return Localizations.of<ExampleLocalizations>(
      context,
      ExampleLocalizations,
    );
  }

  static const LocalizationsDelegate<ExampleLocalizations> delegate =
      _ExampleLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'formio_kit Studio'**
  String get appTitle;

  /// No description provided for @tabEnterprise.
  ///
  /// In en, this message translates to:
  /// **'Enterprise'**
  String get tabEnterprise;

  /// No description provided for @tabWizard.
  ///
  /// In en, this message translates to:
  /// **'Wizard'**
  String get tabWizard;

  /// No description provided for @tabCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom UI'**
  String get tabCustom;

  /// No description provided for @tabViewer.
  ///
  /// In en, this message translates to:
  /// **'Viewer & JSON'**
  String get tabViewer;

  /// No description provided for @toggleLanguageTooltip.
  ///
  /// In en, this message translates to:
  /// **'Switch language (AR / EN)'**
  String get toggleLanguageTooltip;

  /// No description provided for @toggleThemeTooltip.
  ///
  /// In en, this message translates to:
  /// **'Switch Light / Dark theme'**
  String get toggleThemeTooltip;

  /// No description provided for @toggleVisualStyleTooltip.
  ///
  /// In en, this message translates to:
  /// **'Toggle Adaptive / Cupertino style'**
  String get toggleVisualStyleTooltip;

  /// No description provided for @enterpriseBanner.
  ///
  /// In en, this message translates to:
  /// **'Live O(1) reactive form: JSONLogic & Form.io logic rules, cascading lazyLoad remote selects, calendar textfields, exact FormioDecimal SAR VAT, DataGrid, files, and SVG signature.'**
  String get enterpriseBanner;

  /// No description provided for @wizardBanner.
  ///
  /// In en, this message translates to:
  /// **'Multi-step Form.io Wizard with per-step validation, SAR & 3-decimal LYD presets, survey matrix, Western numerals (0123456789), and automatic scroll-to-first-error.'**
  String get wizardBanner;

  /// No description provided for @customBanner.
  ///
  /// In en, this message translates to:
  /// **'Universal Design-System tokens (FormioThemeData) + FormioComponentRegistry: switch dropdown, radio, DataGrid, file, and gradient panel styles live.'**
  String get customBanner;

  /// No description provided for @viewerBanner.
  ///
  /// In en, this message translates to:
  /// **'Zero-Latency FormioSubmissionViewer: toggle between raw Fallback mode and Schema-enriched mode (with calculated-field fallback & Tafqeet), or edit JSON live.'**
  String get viewerBanner;

  /// No description provided for @modeEditable.
  ///
  /// In en, this message translates to:
  /// **'Editable form'**
  String get modeEditable;

  /// No description provided for @modeReadOnly.
  ///
  /// In en, this message translates to:
  /// **'Read-only preview'**
  String get modeReadOnly;

  /// No description provided for @styleSelectAnchored.
  ///
  /// In en, this message translates to:
  /// **'Anchored select'**
  String get styleSelectAnchored;

  /// No description provided for @styleSelectSheet.
  ///
  /// In en, this message translates to:
  /// **'Bottom-sheet select'**
  String get styleSelectSheet;

  /// No description provided for @styleGridTable.
  ///
  /// In en, this message translates to:
  /// **'Table grid'**
  String get styleGridTable;

  /// No description provided for @styleGridCards.
  ///
  /// In en, this message translates to:
  /// **'Card grid'**
  String get styleGridCards;

  /// No description provided for @stylePresetDefault.
  ///
  /// In en, this message translates to:
  /// **'M3 Default'**
  String get stylePresetDefault;

  /// No description provided for @stylePresetGradient.
  ///
  /// In en, this message translates to:
  /// **'Gradient Enterprise'**
  String get stylePresetGradient;

  /// No description provided for @styleFileDropzone.
  ///
  /// In en, this message translates to:
  /// **'Dropzone file'**
  String get styleFileDropzone;

  /// No description provided for @styleFileButton.
  ///
  /// In en, this message translates to:
  /// **'Button file'**
  String get styleFileButton;

  /// No description provided for @showWithSchema.
  ///
  /// In en, this message translates to:
  /// **'With schema'**
  String get showWithSchema;

  /// No description provided for @showRawFallback.
  ///
  /// In en, this message translates to:
  /// **'Raw data'**
  String get showRawFallback;

  /// No description provided for @editLiveSchema.
  ///
  /// In en, this message translates to:
  /// **'Live JSON Schema Playground'**
  String get editLiveSchema;

  /// No description provided for @applySchemaButton.
  ///
  /// In en, this message translates to:
  /// **'Render JSON Schema'**
  String get applySchemaButton;

  /// No description provided for @invalidJsonMessage.
  ///
  /// In en, this message translates to:
  /// **'Invalid JSON schema syntax.'**
  String get invalidJsonMessage;

  /// No description provided for @submissionDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Validated Submission Payload'**
  String get submissionDialogTitle;

  /// No description provided for @closeButton.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get closeButton;

  /// No description provided for @draftSavedToast.
  ///
  /// In en, this message translates to:
  /// **'Auto-saved draft ({count} fields)'**
  String draftSavedToast(String count);

  /// No description provided for @validationFailedToast.
  ///
  /// In en, this message translates to:
  /// **'Please fix {count} highlighted field(s).'**
  String validationFailedToast(String count);

  /// No description provided for @sampleFilePicked.
  ///
  /// In en, this message translates to:
  /// **'Previewing {fileName}'**
  String sampleFilePicked(String fileName);

  /// No description provided for @decimalExactString.
  ///
  /// In en, this message translates to:
  /// **'Decimals: String'**
  String get decimalExactString;

  /// No description provided for @decimalNumbersOnly.
  ///
  /// In en, this message translates to:
  /// **'Decimals: Numbers Only'**
  String get decimalNumbersOnly;

  /// No description provided for @decimalJsonNumber.
  ///
  /// In en, this message translates to:
  /// **'Decimals: JSON num'**
  String get decimalJsonNumber;

  /// No description provided for @envelopeRawData.
  ///
  /// In en, this message translates to:
  /// **'Payload: data'**
  String get envelopeRawData;

  /// No description provided for @envelopeFormioServer.
  ///
  /// In en, this message translates to:
  /// **'Payload: Form.io Envelope'**
  String get envelopeFormioServer;

  /// No description provided for @patchIncludeNulls.
  ///
  /// In en, this message translates to:
  /// **'PATCH: includeNulls'**
  String get patchIncludeNulls;

  /// No description provided for @simulate422Chip.
  ///
  /// In en, this message translates to:
  /// **'Simulate HTTP 422'**
  String get simulate422Chip;

  /// No description provided for @simulated422EmailError.
  ///
  /// In en, this message translates to:
  /// **'Server 422: Work email is already registered to another cost center.'**
  String get simulated422EmailError;
}

class _ExampleLocalizationsDelegate
    extends LocalizationsDelegate<ExampleLocalizations> {
  const _ExampleLocalizationsDelegate();

  @override
  Future<ExampleLocalizations> load(Locale locale) {
    return SynchronousFuture<ExampleLocalizations>(
      lookupExampleLocalizations(locale),
    );
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_ExampleLocalizationsDelegate old) => false;
}

ExampleLocalizations lookupExampleLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return ExampleLocalizationsAr();
    case 'en':
      return ExampleLocalizationsEn();
  }

  throw FlutterError(
    'ExampleLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
