import 'package:flutter/widgets.dart';

import '../core/western_digits_normalizer.dart';

/// Bilingual (`en` LTR / `ar` RTL) and extensible user-facing string catalog
/// for `formio_flutter` widgets and validators.
///
/// All numeric placeholders are normalized to standard Western digits
/// (`0123456789`).
@immutable
class FormioLocalizations {
  /// Creates a localization catalog with explicit localized strings.
  const FormioLocalizations({
    required this.localeName,
    required this.submitLabel,
    required this.resetLabel,
    required this.nextLabel,
    required this.previousLabel,
    required this.cancelLabel,
    required this.clearLabel,
    required this.searchHint,
    required this.noResultsLabel,
    required this.selectPlaceholder,
    required this.selectDatePlaceholder,
    required this.selectTimePlaceholder,
    required this.signatureHint,
    required this.attachFileLabel,
    required this.addRowLabel,
    required this.removeRowTooltip,
    required this.yesLabel,
    required this.noLabel,
    required this.emptySubmissionLabel,
    required this.requiredErrorTemplate,
    required this.invalidEmailTemplate,
    required this.invalidUrlTemplate,
    required this.invalidNumberTemplate,
    required this.invalidPatternTemplate,
    required this.minLengthTemplate,
    required this.maxLengthTemplate,
    required this.minWordsTemplate,
    required this.maxWordsTemplate,
    required this.minValueTemplate,
    required this.maxValueTemplate,
    required this.stepIndicatorTemplate,
    this.doneLabel = 'Done',
  });

  /// Built-in English (`en`) localization bundle.
  static const FormioLocalizations en = FormioLocalizations(
    localeName: 'en',
    submitLabel: 'Submit',
    resetLabel: 'Reset',
    nextLabel: 'Next',
    previousLabel: 'Previous',
    cancelLabel: 'Cancel',
    clearLabel: 'Clear',
    searchHint: 'Type to search...',
    noResultsLabel: 'No matching options found',
    selectPlaceholder: 'Select an option',
    selectDatePlaceholder: 'YYYY/MM/DD',
    selectTimePlaceholder: 'HH:MM',
    signatureHint: 'Sign inside this box',
    attachFileLabel: 'Attach file',
    addRowLabel: 'Add another',
    removeRowTooltip: 'Remove row',
    yesLabel: 'Yes',
    noLabel: 'No',
    emptySubmissionLabel: 'No data submitted',
    requiredErrorTemplate: '{field} is required.',
    invalidEmailTemplate: '{field} must be a valid email address.',
    invalidUrlTemplate: '{field} must be a valid URL.',
    invalidNumberTemplate: '{field} must be a valid number.',
    invalidPatternTemplate: '{field} does not match the required format.',
    minLengthTemplate: '{field} must be at least {limit} characters.',
    maxLengthTemplate: '{field} must be at most {limit} characters.',
    minWordsTemplate: '{field} must have at least {limit} words.',
    maxWordsTemplate: '{field} must have at most {limit} words.',
    minValueTemplate: '{field} must be at least {limit}.',
    maxValueTemplate: '{field} must not exceed {limit}.',
    stepIndicatorTemplate: 'Step {current} of {total}',
    doneLabel: 'Done',
  );

  /// Built-in Arabic (`ar`) localization bundle.
  static const FormioLocalizations ar = FormioLocalizations(
    localeName: 'ar',
    submitLabel: 'إرسال',
    resetLabel: 'إعادة تعيين',
    nextLabel: 'التالي',
    previousLabel: 'السابق',
    cancelLabel: 'إلغاء',
    clearLabel: 'مسح',
    searchHint: 'ابحث هنا...',
    noResultsLabel: 'لا توجد خيارات مطابقة',
    selectPlaceholder: 'اختر خياراً',
    selectDatePlaceholder: 'YYYY/MM/DD',
    selectTimePlaceholder: 'HH:MM',
    signatureHint: 'وقّع داخل هذا الإطار',
    attachFileLabel: 'إرفاق ملف',
    addRowLabel: 'إضافة صف جديد',
    removeRowTooltip: 'حذف الصف',
    yesLabel: 'نعم',
    noLabel: 'لا',
    emptySubmissionLabel: 'لا توجد بيانات مرسلة',
    requiredErrorTemplate: 'حقل {field} مطلوب.',
    invalidEmailTemplate: 'يجب أن يكون {field} بريداً إلكترونياً صحيحاً.',
    invalidUrlTemplate: 'يجب أن يكون {field} رابطاً إلكترونياً صحيحاً.',
    invalidNumberTemplate: 'يجب أن يكون {field} رقماً صحيحاً.',
    invalidPatternTemplate: 'صيغة {field} غير مطابقة للنمط المطلوب.',
    minLengthTemplate: 'يجب ألا يقل {field} عن {limit} أحرف.',
    maxLengthTemplate: 'يجب ألا يتجاوز {field} حد {limit} حرفاً.',
    minWordsTemplate: 'يجب ألا يقل {field} عن {limit} كلمات.',
    maxWordsTemplate: 'يجب ألا يتجاوز {field} حد {limit} كلمة.',
    minValueTemplate: 'يجب ألا تقل قيمة {field} عن {limit}.',
    maxValueTemplate: 'يجب ألا تتجاوز قيمة {field} حد {limit}.',
    stepIndicatorTemplate: 'الخطوة {current} من {total}',
    doneLabel: 'تم',
  );

  /// Resolves the active [FormioLocalizations] for [context], falling back to
  /// [ar] or [en] based on the ambient [Locale] when no delegate is registered.
  static FormioLocalizations of(BuildContext context) {
    final provided = Localizations.of<FormioLocalizations>(
      context,
      FormioLocalizations,
    );
    if (provided != null) {
      return provided;
    }
    final locale = Localizations.maybeLocaleOf(context);
    return forLocale(locale);
  }

  /// Resolves a built-in [FormioLocalizations] bundle for [locale].
  static FormioLocalizations forLocale(Locale? locale) {
    final code = locale?.languageCode.toLowerCase();
    if (code == 'ar') {
      return ar;
    }
    return en;
  }

  /// Two-letter ISO 639-1 language code (`en`, `ar`, or custom).
  final String localeName;

  /// Label for submit buttons.
  final String submitLabel;

  /// Label for form reset buttons.
  final String resetLabel;

  /// Label for wizard next-step buttons.
  final String nextLabel;

  /// Label for wizard previous-step buttons.
  final String previousLabel;

  /// Label for modal cancel buttons.
  final String cancelLabel;

  /// Label for clear actions (such as clearing a signature or date).
  final String clearLabel;

  /// Placeholder shown inside searchable select sheets.
  final String searchHint;

  /// Empty-state message inside searchable select sheets.
  final String noResultsLabel;

  /// Default placeholder for unselected dropdowns.
  final String selectPlaceholder;

  /// Default placeholder for empty date inputs.
  final String selectDatePlaceholder;

  /// Default placeholder for empty time inputs.
  final String selectTimePlaceholder;

  /// Watermark hint inside an empty signature canvas.
  final String signatureHint;

  /// Action label on file attachment triggers.
  final String attachFileLabel;

  /// Action label for adding a new row to a `datagrid` or `editgrid`.
  final String addRowLabel;

  /// Accessibility tooltip for removing a row from a repeating grid.
  final String removeRowTooltip;

  /// Positive boolean display text.
  final String yesLabel;

  /// Negative boolean display text.
  final String noLabel;

  /// Message rendered when a read-only submission contains no fields.
  final String emptySubmissionLabel;

  /// Template for required-field errors (`{field}`).
  final String requiredErrorTemplate;

  /// Template for invalid email errors (`{field}`).
  final String invalidEmailTemplate;

  /// Template for invalid URL errors (`{field}`).
  final String invalidUrlTemplate;

  /// Template for invalid numeric errors (`{field}`).
  final String invalidNumberTemplate;

  /// Template for regex mismatch errors (`{field}`).
  final String invalidPatternTemplate;

  /// Template for minimum character length errors (`{field}`, `{limit}`).
  final String minLengthTemplate;

  /// Template for maximum character length errors (`{field}`, `{limit}`).
  final String maxLengthTemplate;

  /// Template for minimum word count errors (`{field}`, `{limit}`).
  final String minWordsTemplate;

  /// Template for maximum word count errors (`{field}`, `{limit}`).
  final String maxWordsTemplate;

  /// Template for minimum numeric value errors (`{field}`, `{limit}`).
  final String minValueTemplate;

  /// Template for maximum numeric value errors (`{field}`, `{limit}`).
  final String maxValueTemplate;

  /// Template for wizard step progress (`{current}`, `{total}`).
  final String stepIndicatorTemplate;

  /// Label confirming a multi-select picker (defaults to `Done` so custom
  /// bundles created before this field existed keep compiling).
  final String doneLabel;

  /// Formats a single-field error [template] with [fieldName].
  String formatFieldError(String template, String fieldName) =>
      template.replaceAll('{field}', fieldName);

  /// Formats a bounded error [template] with [fieldName] and [limit] in Western
  /// numerals (`0123456789`).
  String formatLimitError(String template, String fieldName, Object limit) =>
      template
          .replaceAll('{field}', fieldName)
          .replaceAll(
            '{limit}',
            WesternDigitsNormalizer.normalize(limit.toString()),
          );

  /// Formats wizard progress for 1-based [current] and [total] step counts
  /// strictly using Western numerals (`0123456789`).
  String formatStepIndicator(int current, int total) => stepIndicatorTemplate
      .replaceAll(
        '{current}',
        WesternDigitsNormalizer.normalize(current.toString()),
      )
      .replaceAll(
        '{total}',
        WesternDigitsNormalizer.normalize(total.toString()),
      );
}
