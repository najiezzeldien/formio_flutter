import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:formio_kit/formio_kit.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Widget wrapApp(Widget child) {
    return MaterialApp(
      locale: const Locale('en'),
      supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        FormioLocalizationsDelegate.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Scaffold(body: child),
    );
  }

  group('Calculated currency precision', () {
    test('stores ZATCA-rounded SAR values identical to displayed values', () {
      final controller = FormioController(
        schema: FormioSchema.fromJson(const <String, Object?>{
          'components': <Map<String, Object?>>[
            <String, Object?>{
              'type': 'currency',
              'key': 'unitPrice',
              'currency': 'SAR',
              'defaultValue': '1250.50',
            },
            <String, Object?>{
              'type': 'number',
              'key': 'quantity',
              'decimalLimit': 0,
              'defaultValue': 3,
            },
            <String, Object?>{
              'type': 'currency',
              'key': 'subtotal',
              'currency': 'SAR',
              'calculateValue': 'value = data.unitPrice * data.quantity;',
            },
            <String, Object?>{
              'type': 'currency',
              'key': 'vatAmount',
              'currency': 'SAR',
              'calculateValue': 'value = data.subtotal * 0.15;',
            },
            <String, Object?>{
              'type': 'currency',
              'key': 'grandTotal',
              'currency': 'SAR',
              'calculateValue': 'value = data.subtotal + data.vatAmount;',
            },
          ],
        }),
      );
      addTearDown(controller.dispose);

      final data = controller.toSubmissionMap();
      expect(data['subtotal'], equals('3751.50'));
      expect(data['vatAmount'], equals('562.73'));
      expect(data['grandTotal'], equals('4314.23'));
    });

    test('truncates calculated LYD values to 3 decimals downward', () {
      final controller = FormioController(
        schema: FormioSchema.fromJson(const <String, Object?>{
          'components': <Map<String, Object?>>[
            <String, Object?>{
              'type': 'currency',
              'key': 'balance',
              'currency': 'LYD',
              'calculateValue': 'value = 10 / 3;',
            },
          ],
        }),
      );
      addTearDown(controller.dispose);

      expect(controller.getValue('balance'), equals('3.333'));
    });
  });

  group('FormioController.updateSchema', () {
    test('preserves entered values and active wizard step on relocalize', () {
      Map<String, Object?> wizardJson(String firstTitle) => <String, Object?>{
        'display': 'wizard',
        'components': <Map<String, Object?>>[
          <String, Object?>{
            'type': 'panel',
            'key': 'p1',
            'title': firstTitle,
            'components': <Map<String, Object?>>[
              <String, Object?>{'type': 'textfield', 'key': 'name'},
            ],
          },
          <String, Object?>{
            'type': 'panel',
            'key': 'p2',
            'title': 'Second',
            'components': <Map<String, Object?>>[
              <String, Object?>{'type': 'textfield', 'key': 'city'},
            ],
          },
        ],
      };

      final controller = FormioController(
        schema: FormioSchema.fromJson(wizardJson('First')),
      );
      addTearDown(controller.dispose);

      controller.setValue('name', 'Najd Tech');
      expect(controller.nextWizardStep(), isTrue);
      expect(controller.currentWizardStep, equals(1));

      controller.updateSchema(FormioSchema.fromJson(wizardJson('الأولى')));

      expect(controller.currentWizardStep, equals(1));
      expect(controller.getValue('name'), equals('Najd Tech'));
    });
  });

  group('Robustness, visibility cascade, and reveal-first-error', () {
    test('FormioThemeData has value equality to avoid needless rebuilds', () {
      final material = ThemeData(colorSchemeSeed: const Color(0xFF0F766E));
      expect(
        FormioThemeData.fromMaterialTheme(material),
        equals(FormioThemeData.fromMaterialTheme(material)),
      );
      expect(
        FormioThemeData.fromMaterialTheme(material).hashCode,
        equals(FormioThemeData.fromMaterialTheme(material).hashCode),
      );
    });

    test('rejects pathological exponents without freezing the isolate', () {
      final stopwatch = Stopwatch()..start();
      expect(FormioDecimal.tryParse('1e999999999'), isNull);
      expect(
        FormioDecimal.tryParse('1e3'),
        equals(FormioDecimal.fromInt(1000)),
      );
      expect(stopwatch.elapsedMilliseconds, lessThan(200));
    });

    test(
      'children of a conditionally hidden panel are cleared and skipped',
      () {
        final controller = FormioController(
          schema: FormioSchema.fromJson(const <String, Object?>{
            'components': <Map<String, Object?>>[
              <String, Object?>{
                'type': 'checkbox',
                'key': 'hasCompany',
                'defaultValue': true,
              },
              <String, Object?>{
                'type': 'panel',
                'key': 'companyPanel',
                'conditional': <String, Object?>{
                  'show': true,
                  'when': 'hasCompany',
                  'eq': 'true',
                },
                'components': <Map<String, Object?>>[
                  <String, Object?>{
                    'type': 'textfield',
                    'key': 'companyName',
                    'defaultValue': 'Najd Tech',
                    'validate': <String, Object?>{'required': true},
                  },
                ],
              },
            ],
          }),
        );
        addTearDown(controller.dispose);

        expect(
          controller.toSubmissionMap()['companyName'],
          equals('Najd Tech'),
        );

        controller
          ..setValue('companyName', '')
          ..setValue('hasCompany', false);

        expect(controller.stateOf('companyName').isVisible, isFalse);
        expect(
          controller.toSubmissionMap().containsKey('companyName'),
          isFalse,
        );
        expect(controller.validateAll().isValid, isTrue);
      },
    );

    testWidgets('submit reveals an unmounted first error in a lazy ListView', (
      tester,
    ) async {
      final schema = FormioSchema.fromJson(<String, Object?>{
        'components': <Map<String, Object?>>[
          for (var i = 0; i < 30; i++)
            <String, Object?>{
              'type': 'textfield',
              'key': 'field$i',
              'label': 'Field $i',
              if (i == 0) 'validate': <String, Object?>{'required': true},
            },
        ],
      });
      List<String>? errors;

      await tester.pumpWidget(
        wrapApp(
          FormioForm(
            schema: schema,
            showDefaultSubmitButton: true,
            onValidationFailed: (e) => errors = e,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Submit'),
        400,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Field 0'), findsNothing);

      await tester.tap(find.text('Submit'));
      await tester.pumpAndSettle();

      expect(errors, hasLength(1));
      expect(find.text('Field 0 is required.'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Field 0')).dy,
        greaterThanOrEqualTo(0),
      );
    });

    testWidgets('wizard submit jumps back to the page holding the error', (
      tester,
    ) async {
      final controller = FormioController(
        schema: FormioSchema.fromJson(const <String, Object?>{
          'display': 'wizard',
          'components': <Map<String, Object?>>[
            <String, Object?>{
              'type': 'panel',
              'key': 'p1',
              'title': 'One',
              'components': <Map<String, Object?>>[
                <String, Object?>{
                  'type': 'textfield',
                  'key': 'org',
                  'label': 'Organization',
                  'validate': <String, Object?>{'required': true},
                },
              ],
            },
            <String, Object?>{
              'type': 'panel',
              'key': 'p2',
              'title': 'Two',
              'components': <Map<String, Object?>>[
                <String, Object?>{'type': 'textfield', 'key': 'city'},
              ],
            },
          ],
        }),
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(wrapApp(FormioForm(controller: controller)));
      controller.setValue('org', 'Najd Tech');
      expect(controller.nextWizardStep(), isTrue);
      await tester.pumpAndSettle();
      expect(find.text('Step 2 of 2'), findsOneWidget);

      controller.setValue('org', '');
      await tester.tap(find.text('Submit'));
      await tester.pumpAndSettle();

      expect(find.text('Step 1 of 2'), findsOneWidget);
      expect(find.text('Organization is required.'), findsOneWidget);
    });

    testWidgets('external controller schema updates rebuild the form', (
      tester,
    ) async {
      FormioSchema single(String label) =>
          FormioSchema.fromJson(<String, Object?>{
            'components': <Map<String, Object?>>[
              <String, Object?>{
                'type': 'textfield',
                'key': 'name',
                'label': label,
              },
            ],
          });
      final controller = FormioController(schema: single('Alpha'));
      addTearDown(controller.dispose);

      await tester.pumpWidget(wrapApp(FormioForm(controller: controller)));
      expect(find.text('Alpha'), findsOneWidget);

      controller.updateSchema(single('Beta'));
      await tester.pump();

      expect(find.text('Beta'), findsOneWidget);
    });

    testWidgets('keyless duplicate layout components never collide', (
      tester,
    ) async {
      final schema = FormioSchema.fromJson(const <String, Object?>{
        'components': <Map<String, Object?>>[
          <String, Object?>{'type': 'button', 'label': 'First'},
          <String, Object?>{'type': 'button', 'label': 'Second'},
          <String, Object?>{'type': 'content', 'html': '<p>A</p>'},
          <String, Object?>{'type': 'content', 'html': '<p>B</p>'},
        ],
      });

      await tester.pumpWidget(wrapApp(FormioForm(schema: schema)));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Second'), findsOneWidget);
      expect(FormioLocalizations.ar.doneLabel, equals('تم'));
    });

    testWidgets(
      'duplicate visible input keys mount with distinct GlobalKeys/FocusNodes and live-sync values',
      (tester) async {
        final schema = FormioSchema.fromJson(const <String, Object?>{
          'components': <Map<String, Object?>>[
            <String, Object?>{
              'type': 'panel',
              'key': 'panel',
              'label': 'Summary Header',
              'components': <Map<String, Object?>>[
                <String, Object?>{
                  'type': 'textfield',
                  'key': 'enrollmentdate',
                  'label': 'Enrollment Date (Mirror)',
                  'disabled': true,
                },
              ],
            },
            <String, Object?>{
              'type': 'panel',
              'key': 'panel',
              'label': 'Editable Details',
              'components': <Map<String, Object?>>[
                <String, Object?>{
                  'type': 'textfield',
                  'key': 'enrollmentdate',
                  'label': 'Enrollment Date (Primary)',
                  'validate': <String, Object?>{'required': true},
                },
              ],
            },
          ],
        });

        final controller = FormioController(
          schema: schema,
          initialData: const <String, Object?>{'enrollmentdate': '2017-12-30'},
        );
        addTearDown(controller.dispose);

        await tester.pumpWidget(wrapApp(FormioForm(controller: controller)));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);

        final textFields = find.byType(TextField);
        expect(textFields, findsNWidgets(2));

        final mirrorField = tester.widget<TextField>(textFields.at(0));
        final primaryField = tester.widget<TextField>(textFields.at(1));
        expect(mirrorField.readOnly, isTrue);
        expect(primaryField.readOnly, isFalse);
        expect(
          identical(mirrorField.focusNode, primaryField.focusNode),
          isFalse,
        );
        expect(mirrorField.controller?.text, equals('2017-12-30'));
        expect(primaryField.controller?.text, equals('2017-12-30'));

        // Typing into the editable field live-syncs the read-only mirror field.
        await tester.enterText(textFields.at(1), '2026-05-01');
        await tester.pump();

        expect(tester.takeException(), isNull);
        expect(
          tester.widget<TextField>(textFields.at(0)).controller?.text,
          equals('2026-05-01'),
        );
        expect(
          controller.toSubmissionMap()['enrollmentdate'],
          equals('2026-05-01'),
        );

        // Swapping schemas while mounted retires old focus nodes/notifiers post-frame cleanly.
        controller.updateSchema(
          FormioSchema.fromJson(const <String, Object?>{
            'components': <Map<String, Object?>>[
              <String, Object?>{
                'type': 'textfield',
                'key': 'differentField',
                'label': 'Different Field',
              },
            ],
          }),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Different Field'), findsOneWidget);
      },
    );

    testWidgets(
      'SubmissionViewer deduplicates repeated visible schema keys by default',
      (tester) async {
        final schema = FormioSchema.fromJson(const <String, Object?>{
          'components': <Map<String, Object?>>[
            <String, Object?>{
              'type': 'datetime',
              'key': 'enrollmentdate',
              'label': 'تاريخ التعيين',
            },
            <String, Object?>{
              'type': 'datetime',
              'key': 'enrollmentdate',
              'label': 'تاريخ التعيين',
            },
          ],
        });

        await tester.pumpWidget(
          wrapApp(
            FormioSubmissionViewer(
              schema: schema,
              data: const <String, Object?>{'enrollmentdate': '2017-12-30'},
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('تاريخ التعيين'), findsOneWidget);
        expect(find.text('2017/12/30'), findsOneWidget);
      },
    );
  });

  group('Input widgets', () {
    testWidgets('RTL keeps LTR order for phone, email, and currency affixes', (
      tester,
    ) async {
      final controller = FormioController(
        schema: FormioSchema.fromJson(const <String, Object?>{
          'components': <Map<String, Object?>>[
            <String, Object?>{
              'type': 'phoneNumber',
              'key': 'mobile',
              'label': 'Mobile',
              'prefix': '+966',
            },
            <String, Object?>{'type': 'email', 'key': 'mail', 'label': 'Mail'},
            <String, Object?>{
              'type': 'currency',
              'key': 'amount',
              'label': 'Amount',
              'currency': 'SAR',
            },
            <String, Object?>{'type': 'textfield', 'key': 'name'},
          ],
        }),
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        wrapApp(
          Directionality(
            textDirection: TextDirection.rtl,
            child: FormioForm(controller: controller),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final fields = find.byType(TextField);
      TextDirection decoratorDirection(int index) => tester
          .element(
            find.descendant(
              of: fields.at(index),
              matching: find.byType(InputDecorator),
            ),
          )
          .dependOnInheritedWidgetOfExactType<Directionality>()!
          .textDirection;

      expect(decoratorDirection(0), TextDirection.ltr);
      expect(
        tester.widget<TextField>(fields.at(1)).textDirection,
        TextDirection.ltr,
      );
      expect(decoratorDirection(2), TextDirection.ltr);
      expect(decoratorDirection(3), TextDirection.rtl);
      expect(tester.widget<TextField>(fields.at(3)).textDirection, isNull);
    });

    testWidgets('DataGrid currency cell keeps partially typed decimals', (
      tester,
    ) async {
      final schema = FormioSchema.fromJson(const <String, Object?>{
        'components': <Map<String, Object?>>[
          <String, Object?>{
            'type': 'datagrid',
            'key': 'items',
            'label': 'Items',
            'components': <Map<String, Object?>>[
              <String, Object?>{
                'type': 'currency',
                'key': 'price',
                'label': 'Price',
                'currency': 'SAR',
              },
            ],
          },
        ],
      });
      final controller = FormioController(schema: schema);
      addTearDown(controller.dispose);

      await tester.pumpWidget(wrapApp(FormioForm(controller: controller)));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), '12.5');
      await tester.pump();

      final editable = tester.widget<EditableText>(find.byType(EditableText));
      expect(editable.controller.text, equals('12.5'));
      final rows = controller.getValue('items')! as List<Object?>;
      expect((rows.first! as Map<Object?, Object?>)['price'], equals('12.50'));
    });

    testWidgets('signature pad draws vertical strokes inside scroll views', (
      tester,
    ) async {
      final controller = FormioController(
        schema: FormioSchema.fromJson(const <String, Object?>{
          'components': <Map<String, Object?>>[
            <String, Object?>{
              'type': 'signature',
              'key': 'sig',
              'label': 'Signature',
            },
          ],
        }),
      );
      addTearDown(controller.dispose);
      final scrollController = ScrollController();
      addTearDown(scrollController.dispose);

      await tester.pumpWidget(
        wrapApp(
          SingleChildScrollView(
            controller: scrollController,
            child: Column(
              children: <Widget>[
                FormioForm(controller: controller, shrinkWrap: true),
                const SizedBox(height: 2000),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.drag(
        find.text(FormioLocalizations.en.signatureHint),
        const Offset(0, -60),
        warnIfMissed: false,
      );
      await tester.pumpAndSettle();

      expect(scrollController.offset, equals(0));
      expect(
        controller.getValue('sig').toString(),
        startsWith('data:image/svg+xml;base64,'),
      );
    });

    testWidgets('SubmissionViewer lists attached file names', (tester) async {
      final schema = FormioSchema.fromJson(const <String, Object?>{
        'components': <Map<String, Object?>>[
          <String, Object?>{
            'type': 'file',
            'key': 'docs',
            'label': 'Documents',
            'multiple': true,
          },
        ],
      });

      await tester.pumpWidget(
        wrapApp(
          FormioSubmissionViewer(
            schema: schema,
            data: const <String, Object?>{
              'docs': <Map<String, Object?>>[
                <String, Object?>{'name': 'quote.pdf', 'size': 1024},
                <String, Object?>{'originalName': 'cr.png', 'size': 2048},
              ],
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('quote.pdf • cr.png'), findsOneWidget);
    });
  });
}
