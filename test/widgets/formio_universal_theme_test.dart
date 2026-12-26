import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter/scheduler.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:formio_kit/formio_kit.dart';
import 'package:material_ui/material_ui.dart';

class _TestAppShell extends StatelessWidget {
  const _TestAppShell({
    required this.child,
    this.themeData,
    this.locale = const Locale('ar'),
  });

  final Widget child;
  final ThemeData? themeData;
  final Locale locale;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      locale: locale,
      theme: themeData,
      supportedLocales: const <Locale>[Locale('ar'), Locale('en')],
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        FormioLocalizationsDelegate.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Scaffold(body: child),
    );
  }
}

void main() {
  group('Idle scheduler retirement & resource lifecycle', () {
    testWidgets(
      'ensureVisualUpdate schedules next-frame disposal when updateSchema or reset runs while idle',
      (tester) async {
        await tester.pumpWidget(const _TestAppShell(child: SizedBox.shrink()));
        await tester.pumpAndSettle();

        final schemaA = FormioSchema.fromJson(const <String, Object?>{
          'display': 'form',
          'components': <Map<String, Object?>>[
            <String, Object?>{
              'type': 'textfield',
              'key': 'retiredField',
              'label': 'Retired',
            },
            <String, Object?>{
              'type': 'textfield',
              'key': 'keptField',
              'label': 'Kept',
            },
          ],
        });
        final schemaB = FormioSchema.fromJson(const <String, Object?>{
          'display': 'form',
          'components': <Map<String, Object?>>[
            <String, Object?>{
              'type': 'number',
              'key': 'replacementNumber',
              'label': 'Replacement',
            },
          ],
        });

        final controller = FormioController(schema: schemaA);
        addTearDown(controller.dispose);

        final retiredNode = schemaA.components.first;
        final retiredNotifier = controller.nodeListenable(retiredNode);
        final retiredFocus = controller.focusNodeForComponent(retiredNode);

        expect(
          SchedulerBinding.instance.schedulerPhase,
          equals(SchedulerPhase.idle),
        );
        expect(SchedulerBinding.instance.hasScheduledFrame, isFalse);

        // Headless controller (no FormioForm setState listener attached):
        // updateSchema retires old notifiers/focus nodes while UI is completely idle.
        controller.updateSchema(schemaB);

        expect(
          SchedulerBinding.instance.hasScheduledFrame,
          isTrue,
          reason: 'ensureVisualUpdate() must wake an idle scheduler so post-frame cleanup runs immediately.',
        );

        await tester.pump();

        expect(
          () => retiredNotifier.addListener(() {}),
          throwsFlutterError,
          reason:
              'Retired ValueNotifier must be disposed on the scheduled frame.',
        );
        expect(
          () => retiredFocus.addListener(() {}),
          throwsFlutterError,
          reason: 'Retired FocusNode must be disposed on the scheduled frame.',
        );

        // Also verify programmatic reset() retiring ephemeral patched keys while idle:
        controller.patchData(const <String, Object?>{'ephemeralKey': 'temp'});
        final ephemeralListenable = controller.fieldListenable('ephemeralKey');
        await tester.pumpAndSettle();
        expect(SchedulerBinding.instance.hasScheduledFrame, isFalse);

        controller.reset();
        expect(SchedulerBinding.instance.hasScheduledFrame, isTrue);

        await tester.pump();
        expect(
          () => ephemeralListenable.addListener(() {}),
          throwsFlutterError,
        );
      },
    );
  });

  group('Universal fontFamily, Dark Mode, and presentation styles', () {
    final comprehensiveSchema = FormioSchema.fromJson(const <String, Object?>{
      'display': 'form',
      'components': <Map<String, Object?>>[
        <String, Object?>{
          'type': 'panel',
          'key': 'mainPanel',
          'title': 'بيانات الطلب',
          'components': <Map<String, Object?>>[
            <String, Object?>{
              'type': 'textfield',
              'key': 'empName',
              'label': 'اسم الموظف',
              'description': 'أدخل الاسم الرباعي',
              'validate': <String, Object?>{'required': true},
            },
            <String, Object?>{
              'type': 'textfield',
              'key': 'deptName',
              'label': 'الإدارة',
              'defaultValue': 'تقنية المعلومات',
              'disabled': true,
            },
            <String, Object?>{
              'type': 'datetime',
              'key': 'startDate',
              'label': 'تاريخ البداية',
            },
            <String, Object?>{
              'type': 'checkbox',
              'key': 'confirmed',
              'label': 'أقر بصحة البيانات',
              'validate': <String, Object?>{'required': true},
            },
            <String, Object?>{
              'type': 'radio',
              'key': 'ticketType',
              'label': 'نوع التذكرة',
              'values': <Map<String, Object?>>[
                <String, Object?>{'label': 'شركة', 'value': 'company'},
                <String, Object?>{'label': 'نقدي', 'value': 'cash'},
              ],
            },
            <String, Object?>{
              'type': 'select',
              'key': 'city',
              'label': 'المدينة',
              'data': <String, Object?>{
                'values': <Map<String, Object?>>[
                  <String, Object?>{'label': 'الرياض', 'value': 'ruh'},
                  <String, Object?>{'label': 'جدة', 'value': 'jed'},
                  <String, Object?>{'label': 'الدمام', 'value': 'dmm'},
                  <String, Object?>{'label': 'مكة', 'value': 'mkh'},
                  <String, Object?>{'label': 'المدينة المنورة', 'value': 'med'},
                ],
              },
            },
            <String, Object?>{
              'type': 'datagrid',
              'key': 'items',
              'label': 'البنود',
              'components': <Map<String, Object?>>[
                <String, Object?>{
                  'type': 'textfield',
                  'key': 'itemTitle',
                  'label': 'البند',
                  'validate': <String, Object?>{'required': true},
                },
                <String, Object?>{
                  'type': 'number',
                  'key': 'qty',
                  'label': 'الكمية',
                  'defaultValue': 1,
                },
              ],
            },
            <String, Object?>{
              'type': 'survey',
              'key': 'evaluation',
              'label': 'التقييم',
              'questions': <Map<String, Object?>>[
                <String, Object?>{'label': 'جودة الخدمة', 'value': 'q1'},
              ],
              'values': <Map<String, Object?>>[
                <String, Object?>{'label': 'ممتاز', 'value': '5'},
                <String, Object?>{'label': 'جيد', 'value': '4'},
              ],
            },
            <String, Object?>{
              'type': 'file',
              'key': 'attachments',
              'label': 'المرفقات',
            },
            <String, Object?>{
              'type': 'button',
              'key': 'submit',
              'action': 'submit',
              'label': 'إرسال الطلب',
            },
          ],
        },
      ],
    });

    testWidgets(
      'propagates FormioThemeData.fontFamily across all components, overlays, wizards, and viewer',
      (tester) async {
        const customFont = 'BrandCustomArabic';
        const customFormTheme = FormioThemeData(
          fontFamily: customFont,
          fontFamilyFallback: <String>['FallbackSans'],
          radioLayout: FormioRadioLayout.inline,
          dataGridPresentation: FormioDataGridPresentation.table,
          surveyPresentation: FormioSurveyPresentation.matrix,
          filePresentation: FormioFilePresentation.dropzone,
          panelHeaderGradient: LinearGradient(
            colors: <Color>[Color(0xFFE9F3FB), Color(0xFFF3F8FD)],
          ),
          panelHeaderAccentBorder: BorderDirectional(
            start: BorderSide(color: Color(0xFF2896DC), width: 4),
          ),
          primaryButtonGradient: LinearGradient(
            colors: <Color>[Color(0xFF005A8E), Color(0xFF2896DC)],
          ),
        );

        await tester.pumpWidget(
          _TestAppShell(
            child: FormioForm(
              schema: comprehensiveSchema,
              theme: customFormTheme,
              initialData: const <String, Object?>{
                'items': <Map<String, Object?>>[
                  <String, Object?>{'itemTitle': 'جهاز حاسب', 'qty': 2},
                ],
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Verify all EditableText inputs use customFont:
        final editableTexts = tester.widgetList<EditableText>(
          find.byType(EditableText),
        );
        expect(editableTexts, isNotEmpty);
        for (final editable in editableTexts) {
          expect(editable.style.fontFamily, equals(customFont));
        }

        // Open the anchored select dropdown overlay and verify overlay search + options inherit customFont:
        final selectFinder = find.text(
          FormioLocalizations.ar.selectPlaceholder,
        );
        await tester.ensureVisible(selectFinder);
        await tester.pumpAndSettle();
        await tester.tap(selectFinder);
        await tester.pumpAndSettle();

        final overlayOptionText = tester.widget<Text>(find.text('الرياض'));
        expect(overlayOptionText.style?.fontFamily, equals(customFont));

        // Select an option to close overlay:
        await tester.tap(find.text('الرياض'));
        await tester.pumpAndSettle();
        expect(find.text('الرياض'), findsOneWidget);

        // Verify FormioSubmissionViewer also propagates customFont:
        await tester.pumpWidget(
          _TestAppShell(
            child: FormioSubmissionViewer(
              schema: comprehensiveSchema,
              theme: customFormTheme,
              data: const <String, Object?>{
                'empName': 'ناجي عزالدين',
                'city': 'ruh',
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        final viewerValueText = tester.widget<Text>(find.text('ناجي عزالدين'));
        expect(viewerValueText.style?.fontFamily, equals(customFont));

        // Verify FormioWizardStepper step chip numbers & labels propagate customFont:
        final wizardSchema = FormioSchema.fromJson(const <String, Object?>{
          'display': 'wizard',
          'components': <Map<String, Object?>>[
            <String, Object?>{
              'type': 'panel',
              'key': 'w1',
              'title': 'Identity Step',
              'components': <Map<String, Object?>>[
                <String, Object?>{
                  'type': 'textfield',
                  'key': 'fullName',
                  'label': 'Full Name',
                },
              ],
            },
            <String, Object?>{
              'type': 'panel',
              'key': 'w2',
              'title': 'Review Step',
              'components': <Map<String, Object?>>[],
            },
          ],
        });

        await tester.pumpWidget(
          _TestAppShell(
            locale: const Locale('en'),
            child: FormioForm(schema: wizardSchema, theme: customFormTheme),
          ),
        );
        await tester.pumpAndSettle();

        final wizardChipLabel = tester.widget<Text>(find.text('Review Step'));
        expect(wizardChipLabel.style?.fontFamily, equals(customFont));
      },
    );

    testWidgets(
      'inherits host MaterialApp ThemeData fontFamily when FormioThemeData.fontFamily is null',
      (tester) async {
        const hostFont = 'HostProjectTajawal';
        final hostMaterialTheme = ThemeData(fontFamily: hostFont);

        await tester.pumpWidget(
          _TestAppShell(
            themeData: hostMaterialTheme,
            child: FormioForm(schema: comprehensiveSchema),
          ),
        );
        await tester.pumpAndSettle();

        final labelWidget = tester.widget<Text>(find.text('اسم الموظف'));
        expect(labelWidget.style?.fontFamily, equals(hostFont));

        for (final editable in tester.widgetList<EditableText>(
          find.byType(EditableText),
        )) {
          expect(editable.style.fontFamily, equals(hostFont));
        }
      },
    );

    testWidgets(
      'renders cleanly in Dark Mode without hardcoded white fills on inputs or dropdown overlays',
      (tester) async {
        await tester.pumpWidget(
          _TestAppShell(
            themeData: ThemeData.dark(useMaterial3: true),
            child: FormioForm(
              schema: comprehensiveSchema,
              theme: const FormioThemeData(
                dataGridPresentation: FormioDataGridPresentation.table,
                surveyPresentation: FormioSurveyPresentation.matrix,
              ),
              initialData: const <String, Object?>{
                'items': <Map<String, Object?>>[
                  <String, Object?>{'itemTitle': 'بند داكن', 'qty': 1},
                ],
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Open anchored select menu in Dark Mode:
        final darkSelectFinder = find.text(
          FormioLocalizations.ar.selectPlaceholder,
        );
        await tester.ensureVisible(darkSelectFinder);
        await tester.pumpAndSettle();
        await tester.tap(darkSelectFinder);
        await tester.pumpAndSettle();

        // Ensure zero BoxDecoration inside FormioForm or its overlay fell back to Colors.white:
        final containers = tester.widgetList<Container>(find.byType(Container));
        for (final container in containers) {
          final dec = container.decoration;
          if (dec is BoxDecoration && dec.color != null) {
            expect(
              dec.color,
              isNot(equals(Colors.white)),
              reason:
                  'Dark Mode Formio widgets must never hardcode Colors.white.',
            );
            expect(
              dec.color,
              isNot(equals(const Color(0xFFF1F4F9))),
              reason: 'Dark Mode Formio widgets must never hardcode light-only disabled fill.',
            );
          }
        }
      },
    );

    testWidgets(
      'supports bottomSheet select presentation, datagrid table add/remove, and survey matrix selection',
      (tester) async {
        final controller = FormioController(schema: comprehensiveSchema);
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          _TestAppShell(
            child: FormioForm(
              controller: controller,
              theme: const FormioThemeData(
                selectPresentation: FormioSelectPresentation.bottomSheet,
                dataGridPresentation: FormioDataGridPresentation.table,
                surveyPresentation: FormioSurveyPresentation.matrix,
                suppressSubmitButton: true,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // suppressSubmitButton hides embedded submit button in non-wizard forms:
        expect(find.text('إرسال الطلب'), findsNothing);

        // Open bottom-sheet select and pick جدة:
        final sheetSelectFinder = find.text(
          FormioLocalizations.ar.selectPlaceholder,
        );
        await tester.ensureVisible(sheetSelectFinder);
        await tester.pumpAndSettle();
        await tester.tap(sheetSelectFinder);
        await tester.pumpAndSettle();
        await tester.tap(find.text('جدة'));
        await tester.pumpAndSettle();
        expect(controller.getValue('city'), equals('jed'));

        // DataGrid initializes with 1 default row; adding two yields 3 rows, removing one yields 2:
        final addRowFinder = find.text(FormioLocalizations.ar.addRowLabel);
        await tester.ensureVisible(addRowFinder);
        await tester.pumpAndSettle();
        await tester.tap(addRowFinder);
        await tester.pumpAndSettle();
        await tester.ensureVisible(addRowFinder);
        await tester.pumpAndSettle();
        await tester.tap(addRowFinder);
        await tester.pumpAndSettle();
        expect((controller.getValue('items') as List<Object?>).length, 3);

        final removeRowFinder = find
            .byTooltip(FormioLocalizations.ar.removeRowTooltip)
            .first;
        await tester.ensureVisible(removeRowFinder);
        await tester.pumpAndSettle();
        await tester.tap(removeRowFinder);
        await tester.pumpAndSettle();
        expect((controller.getValue('items') as List<Object?>).length, 2);

        // Tap first rating dot in survey matrix:
        final evaluationFinder = find.text('جودة الخدمة');
        await tester.ensureVisible(evaluationFinder);
        await tester.pumpAndSettle();
        await tester.tap(find.byType(InkWell).last);
        await tester.pumpAndSettle();
      },
    );

    test('FormioThemeData value equality and copyWith cover list and presentation tokens', () {
      const a = FormioThemeData(
        fontFamily: 'Cairo',
        fontFamilyFallback: <String>['Arial'],
        radioLayout: FormioRadioLayout.inline,
        dataGridPresentation: FormioDataGridPresentation.table,
        panelBoxShadow: <BoxShadow>[
          BoxShadow(color: Colors.black12, blurRadius: 8),
        ],
      );
      final b = a.copyWith();
      final c = a.copyWith(fontFamily: 'Inter');

      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(a, isNot(equals(c)));
    });
  });
}
