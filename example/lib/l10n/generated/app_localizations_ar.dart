// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class ExampleLocalizationsAr extends ExampleLocalizations {
  ExampleLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'استوديو formio_flutter';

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
      'نموذج تفاعلي بسرعة O(1): شروط JSONLogic، حسابات مالية دقيقة FormioDecimal (ريال/دينار)، محول قوائم عن بُعد، جدول متكرر DataGrid، مرفقات، وتوقيع إلكتروني.';

  @override
  String get wizardBanner =>
      'معالج متعدد الخطوات (Wizard) مع تحقق مستقل لكل خطوة، شريط تقدم، أرقام قياسية (0123456789)، وتمرير تلقائي لأول حقل غير مكتمل.';

  @override
  String get customBanner =>
      'مرونة التصميم عبر FormioComponentRegistry: استبدال الحقول بتقييم نجوم مخصص وبطاقات أولوية بنفس مخطط Form.io JSON دون تعديل المحرك.';

  @override
  String get viewerBanner =>
      'عارض الإرساليات الفوري FormioSubmissionViewer: جرّب التبديل بين العرض الفوري بدون Schema والعرض المثرى بالـ Schema، أو عدّل JSON مباشرة.';

  @override
  String get showWithSchema => 'عرض مثرى بالـ Schema';

  @override
  String get showRawFallback => 'عرض فوري بدون Schema';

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
}
