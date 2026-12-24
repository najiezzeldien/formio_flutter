import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:formio_flutter/formio_flutter.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Widget wrapApp(Widget child, {Locale locale = const Locale('ar')}) {
    return MaterialApp(
      locale: locale,
      supportedLocales: const <Locale>[Locale('ar'), Locale('en')],
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        FormioLocalizationsDelegate.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Scaffold(body: SingleChildScrollView(child: child)),
    );
  }

  group('Pure-Dart Form.io JS Subset, moment(...), and Safety Budget', () {
    const evaluator = FormioExpressionEvaluator();

    test('computes HR leave days via moment.diff, add, and comparisons', () {
      final res = evaluator.evaluateAssignment(
        '''
        // Multi-line Form.io leave duration script
        var start = moment(data.beginDate);
        var end = moment(data.returnDate);
        if (!start.isValid() || !end.isValid() || end.isBefore(start)) {
          value = 0;
        } else {
          value = end.diff(start, 'days') + 1;
        }
        ''',
        <String, Object?>{
          'data': <String, Object?>{
            'beginDate': '2026-01-20T00:00:00',
            'returnDate': '2026-01-24T00:00:00',
          },
        },
      );
      expect(res, equals(5));

      final shifted = evaluator.evaluateAssignment(
        "value = moment('2026-05-10').add(10, 'days').format('YYYY-MM-DD');",
        const <String, Object?>{},
      );
      expect(shifted, equals('2026-05-20'));

      final unsetApiDate = evaluator.evaluateAssignment(
        'value = moment(data.unsetDate).isValid();',
        <String, Object?>{
          'data': <String, Object?>{
            'unsetDate': <String, Object?>{'Year': 1, 'Month': 1, 'Day': 1},
          },
        },
      );
      expect(unsetApiDate, isFalse);
    });

    test('executes loops, closures, Array.reduce, RegExp, and Math', () {
      final controller = FormioController(
        schema: FormioSchema.fromJson(const <String, Object?>{
          'components': <Map<String, Object?>>[
            <String, Object?>{
              'type': 'datagrid',
              'key': 'items',
              'components': <Map<String, Object?>>[
                <String, Object?>{'type': 'number', 'key': 'qty'},
                <String, Object?>{
                  'type': 'currency',
                  'key': 'amount',
                  'currency': 'SAR',
                },
              ],
            },
            <String, Object?>{
              'type': 'currency',
              'key': 'gridSum',
              'currency': 'SAR',
              'calculateValue': 'value = (data.items || []).reduce((sum, r) => sum + (r.qty * r.amount), 0);',
            },
            <String, Object?>{
              'type': 'currency',
              'key': 'loopSum',
              'currency': 'SAR',
              'calculateValue': '''
                var acc = 0;
                var list = data.items || [];
                for (var i = 0; i < list.length; i++) {
                  acc += list[i].amount;
                }
                value = acc;
              ''',
            },
          ],
        }),
        initialData: const <String, Object?>{
          'items': <Map<String, Object?>>[
            <String, Object?>{'qty': 2, 'amount': '125.25'},
            <String, Object?>{'qty': 1, 'amount': '49.50'},
          ],
        },
      );
      addTearDown(controller.dispose);

      expect(controller.getValue('gridSum'), equals('300.00'));
      expect(controller.getValue('loopSum'), equals('174.75'));

      final chained = evaluator.evaluateAssignment(
        'value = (1.25 * 2) + (2.25 * 3) + Math.max(0.5, 0.75);',
        const <String, Object?>{},
      );
      expect(chained, equals(10));

      final jsonSerialized = evaluator.evaluateAssignment(
        'value = JSON.stringify({ total: 1.25 + 2.5 });',
        const <String, Object?>{},
      );
      expect(jsonSerialized, equals('{"total":"3.75"}'));
    });

    test('validates multi-line custom JS with regex literals', () {
      final component = FormioComponentSchema.fromJson(const <String, Object?>{
        'type': 'textfield',
        'key': 'nationalId',
        'label': 'رقم الهوية',
        'validate': <String, Object?>{
          'custom': r'''
            if (!/^[12]\d{9}$/.test(String(input || '').trim())) {
              valid = 'رقم الهوية الوطنية يجب أن يبدأ بـ 1 أو 2 ويتكون من 10 أرقام';
            } else {
              valid = true;
            }
          ''',
        },
      });
      const validator = FormioValidator();

      expect(
        validator.validate(
          component: component,
          value: '3091618338',
          data: const <String, Object?>{},
          localizations: FormioLocalizations.ar,
        ),
        contains('10 أرقام'),
      );
      expect(
        validator.validate(
          component: component,
          value: '1091618338',
          data: const <String, Object?>{},
          localizations: FormioLocalizations.ar,
        ),
        isNull,
      );
    });

    test('invokes host-registered pure-Dart customFunctions', () {
      final controller = FormioController(
        schema: FormioSchema.fromJson(const <String, Object?>{
          'components': <Map<String, Object?>>[
            <String, Object?>{
              'type': 'number',
              'key': 'days',
              'defaultValue': 5,
            },
            <String, Object?>{
              'type': 'number',
              'key': 'netDays',
              'calculateValue': 'value = deductWeekend(data.days, 2);',
            },
          ],
        }),
        customFunctions: <String, FormioCustomFunction>{
          'deductWeekend': (args) {
            final d = FormioDecimal.tryParse(args[0])?.toSafeInt() ?? 0;
            final w = FormioDecimal.tryParse(args[1])?.toSafeInt() ?? 0;
            return d - w;
          },
        },
      );
      addTearDown(controller.dispose);

      expect(controller.getValue('netDays'), equals(3));
    });

    test('aborts runaway infinite loops instantly under step budget', () {
      final sw = Stopwatch()..start();
      final result = evaluator.evaluateAssignment(
        'while (true) { var x = 1; }',
        const <String, Object?>{},
      );
      expect(result, isNull);
      expect(sw.elapsedMilliseconds, lessThan(250));
    });
  });

  group('FormioTafqeet & Timezone Wall-Clock Parity', () {
    test('spells SAR (2 decimals) and LYD (3 decimals) in Arabic and English', () {
      expect(
        FormioTafqeet.format('18868.00', currencyCode: 'SAR', locale: 'ar'),
        equals(
          'فقط ثمانية عشر ألفاً وثمانمائة وثمانية وستون ريالاً سعودياً لا غير',
        ),
      );
      expect(
        FormioTafqeet.format('1500.759', currencyCode: 'LYD', locale: 'ar'),
        equals(
          'فقط ألف وخمسمائة دينار ليبي وسبعمائة وتسعة وخمسون درهماً لا غير',
        ),
      );
      expect(
        FormioTafqeet.format('4314.23', currencyCode: 'SAR', locale: 'en'),
        equals(
          'Four Thousand Three Hundred Fourteen Saudi Riyals and Twenty-Three Halalas Only',
        ),
      );
    });

    test(
      'preserves +03:00 offset and naive timestamps without double shift',
      () {
        const riyadh = FormioTimezone.asiaRiyadh;
        expect(
          riyadh.formatIsoString(
            '2026-12-06T14:50:42.473+03:00',
            includeTime: true,
          ),
          equals('2026/12/06 14:50'),
        );
        expect(
          riyadh.formatIsoString('2026-12-24T09:30:00.000Z', includeTime: true),
          equals('2026/12/24 12:30'),
        );
        expect(
          riyadh.formatIsoString('2026-01-20T08:15:00', includeTime: true),
          equals('2026/01/20 08:15'),
        );
      },
    );
  });

  group('FormioSubmissionViewer conditionals, empty grids, and hooks', () {
    testWidgets(
      'hides conditionally hidden fields, skips empty grids, renders Tafqeet and custom slots',
      (tester) async {
        final schema = FormioSchema.fromJson(const <String, Object?>{
          'components': <Map<String, Object?>>[
            <String, Object?>{
              'type': 'textfield',
              'key': 'residencyNumber',
              'label': 'رقم الإقامة',
            },
            <String, Object?>{
              'type': 'currency',
              'key': 'totalAmount',
              'label': 'الإجمالي',
              'currency': 'SAR',
            },
            <String, Object?>{
              'type': 'checkbox',
              'key': 'q28',
              'label': 'تم تصفية العهد',
            },
            <String, Object?>{
              'type': 'textfield',
              'key': 'q31Note',
              'label': 'ملاحظة إغلاق العهدة',
              'conditional': <String, Object?>{
                'show': true,
                'when': 'q28',
                'eq': 'true',
              },
            },
            <String, Object?>{
              'type': 'panel',
              'key': 'emptyGridPanel',
              'label': 'جدول فارغ',
              'components': <Map<String, Object?>>[
                <String, Object?>{
                  'type': 'datagrid',
                  'key': 'emptyGrid',
                  'label': 'البنود',
                  'components': <Map<String, Object?>>[
                    <String, Object?>{'type': 'textfield', 'key': 'i33'},
                  ],
                },
              ],
            },
          ],
        });

        await tester.pumpWidget(
          wrapApp(
            FormioSubmissionViewer(
              schema: schema,
              showCurrencyInWords: true,
              fieldFilter: (field) => field.key != 'residencyNumber',
              headerBuilder: (_) => const Text('HEADER_BANNER'),
              footerBuilder: (_) => const Text('FOOTER_VERIFICATION'),
              data: const <String, Object?>{
                'residencyNumber': '1234567890',
                'totalAmount': '18868.00',
                'q28': false,
                'q31Note': 'يجب أن يختفي',
                'emptyGrid': <Map<String, Object?>>[
                  <String, Object?>{'i33': ''},
                ],
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('HEADER_BANNER'), findsOneWidget);
        expect(find.text('FOOTER_VERIFICATION'), findsOneWidget);
        expect(find.text('18,868.00 SAR'), findsOneWidget);
        expect(find.textContaining('ثمانية عشر ألفاً'), findsOneWidget);
        expect(find.text('رقم الإقامة'), findsNothing);
        expect(find.text('يجب أن يختفي'), findsNothing);
        expect(find.text('جدول فارغ'), findsNothing);

        final amountText = tester.widget<Text>(find.text('18,868.00 SAR'));
        expect(amountText.textDirection, TextDirection.ltr);
        expect(amountText.textAlign, TextAlign.left);
      },
    );
  });
}
