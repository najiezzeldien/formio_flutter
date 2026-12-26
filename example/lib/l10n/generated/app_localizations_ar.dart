// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class ExampleLocalizationsAr extends ExampleLocalizations {
  ExampleLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'استوديو formio_kit';

  @override
  String get tabEnterprise => 'نموذج الأعمال';

  @override
  String get tabWizard => 'المعالج المتعدد';

  @override
  String get tabCustom => 'تخصيص الواجهة';

  @override
  String get tabViewer => 'العارض و JSON';

  @override
  String get toggleLanguageTooltip => 'تبديل اللغة (عربي / EN)';

  @override
  String get toggleThemeTooltip => 'تبديل الوضع الفاتح / الداكن';

  @override
  String get toggleVisualStyleTooltip => 'تبديل نمط Material / Cupertino';

  @override
  String get enterpriseBanner =>
      'نموذج تفاعلي بسرعة O(1): شروط JSONLogic وقواعد logic، قوائم كسولة مترابطة (lazyLoad + filter)، تقويم مدمج، حسابات FormioDecimal، جدول DataGrid، مرفقات، وتوقيع.';

  @override
  String get wizardBanner =>
      'معالج متعدد الخطوات (Wizard) مع تحقق مستقل لكل خطوة، عملتي الريال والدينار الليبي (3 خانات)، مصفوفة Survey، أرقام قياسية (0123456789)، وتمرير تلقائي لأول خطأ.';

  @override
  String get customBanner =>
      'رموز التصميم الشاملة (FormioThemeData) + FormioComponentRegistry: جرّب التبديل الفوري لأنماط القوائم والجداول والمرفقات وتدرجات اللوحات.';

  @override
  String get viewerBanner =>
      'عارض الإرساليات الفوري FormioSubmissionViewer: بدّل بين العرض الخام والعرض المثرى بالـ Schema (مع حساب الإجماليات والتفقيط)، أو عدّل JSON مباشرة.';

  @override
  String get modeEditable => 'وضع الإدخال';

  @override
  String get modeReadOnly => 'معاينة للقراءة فقط';

  @override
  String get styleSelectAnchored => 'قائمة ملتصقة';

  @override
  String get styleSelectSheet => 'قائمة سفلية';

  @override
  String get styleGridTable => 'جدول أفقي';

  @override
  String get styleGridCards => 'بطاقات مكدسة';

  @override
  String get stylePresetDefault => 'النمط القياسي';

  @override
  String get stylePresetGradient => 'تدرج مؤسسي';

  @override
  String get styleFileDropzone => 'منطقة سحب ملف';

  @override
  String get styleFileButton => 'زر إرفاق مدمج';

  @override
  String get showWithSchema => 'مع المخطط';

  @override
  String get showRawFallback => 'بيانات خام';

  @override
  String get editLiveSchema => 'مختبر تعديل JSON Schema المباشر';

  @override
  String get applySchemaButton => 'تطبيق وبناء المخطط';

  @override
  String get invalidJsonMessage => 'صيغة JSON غير صالحة.';

  @override
  String get submissionDialogTitle => 'بيانات الإرسالية المعتمدة (JSON)';

  @override
  String get closeButton => 'إغلاق';

  @override
  String draftSavedToast(String count) {
    return 'تم الحفظ التلقائي للمسودة ($count حقول)';
  }

  @override
  String validationFailedToast(String count) {
    return 'يرجى تصحيح $count حقول محددة.';
  }

  @override
  String sampleFilePicked(String fileName) {
    return 'معاينة المرفق $fileName';
  }

  @override
  String get decimalExactString => 'العشري: نص دقيق';

  @override
  String get decimalNumbersOnly => 'العشري: الأرقام فقط';

  @override
  String get decimalJsonNumber => 'العشري: رقم JSON';

  @override
  String get envelopeRawData => 'المخرج: data';

  @override
  String get envelopeFormioServer => 'المخرج: مغلّف Form.io';

  @override
  String get patchIncludeNulls => 'تحديث PATCH: تضمين null';

  @override
  String get simulate422Chip => 'محاكاة خطأ 422';

  @override
  String get simulated422EmailError =>
      'رفض الخادم (422): البريد الإلكتروني مرتبط بمركز تكلفة آخر.';
}
