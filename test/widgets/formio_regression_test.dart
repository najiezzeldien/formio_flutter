import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:formio_kit/formio_kit.dart';
import 'package:material_ui/material_ui.dart';

class _RecordingNetworkAdapter implements FormioNetworkAdapter {
  _RecordingNetworkAdapter(this.handler);

  final Future<Object?> Function(String url, FormioComponentSchema component)
  handler;
  final List<String> requestedUrls = <String>[];

  @override
  Future<Object?> fetchJson({
    required String url,
    required FormioComponentSchema component,
    Map<String, String> headers = const <String, String>{},
  }) {
    requestedUrls.add(url);
    return handler(url, component);
  }
}

class _RecordingFileAdapter implements FormioFileAdapter {
  final List<FormioFileData> openedFiles = <FormioFileData>[];

  @override
  Future<List<FormioFileData>> pickFiles({
    required FormioComponentSchema component,
    required bool allowMultiple,
  }) async => const <FormioFileData>[];

  @override
  Future<void> openFile(FormioFileData file) async {
    openedFiles.add(file);
  }
}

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

    testWidgets(
      'ignores empty validate.json="", executes Form.io logic to unhide return date, compares JS Dates, and opens inline anchored dropdown',
      (tester) async {
        final leaveSchema = FormioSchema.fromJson(const <String, Object?>{
          'components': <Map<String, Object?>>[
            <String, Object?>{
              'type': 'panel',
              'key': 'empdata',
              'title': 'بيانات الموظف',
              'label': 'Panel',
              'components': <Map<String, Object?>>[
                <String, Object?>{
                  'type': 'select',
                  'key': 'vactiontype',
                  'label': 'نوع الإجازة',
                  'data': <String, Object?>{
                    'values': <Map<String, Object?>>[
                      <String, Object?>{'label': 'سنوية', 'value': '1'},
                      <String, Object?>{'label': 'مرضية', 'value': '6'},
                      <String, Object?>{'label': 'حج', 'value': '18'},
                      <String, Object?>{'label': 'زواج', 'value': '5'},
                      <String, Object?>{'label': 'وفاة', 'value': '9'},
                    ],
                  },
                  'validate': <String, Object?>{
                    'required': false,
                    'json': '',
                    'custom': '',
                  },
                },
                <String, Object?>{
                  'type': 'datetime',
                  'key': 'begindatevaction',
                  'label': 'تاريخ بداية الإجازة',
                  'format': 'yyyy-MM-dd hh:mm a',
                  'enableTime': true,
                },
                <String, Object?>{
                  'type': 'datetime',
                  'key': 'Vationreturn',
                  'label': 'تاريخ العودة',
                  'hidden': true,
                  'format': 'yyyy-MM-dd hh:mm a',
                  'enableTime': true,
                  'logic': <Map<String, Object?>>[
                    <String, Object?>{
                      'name': 'showReturnDate',
                      'trigger': <String, Object?>{
                        'type': 'javascript',
                        'javascript': 'return !!data.begindatevaction;',
                      },
                      'actions': <Map<String, Object?>>[
                        <String, Object?>{
                          'type': 'property',
                          'property': <String, Object?>{
                            'value': 'hidden',
                            'type': 'boolean',
                          },
                          'state': false,
                        },
                      ],
                    },
                    <String, Object?>{
                      'name': 'hideReturnDate',
                      'trigger': <String, Object?>{
                        'type': 'javascript',
                        'javascript': 'return !data.begindatevaction;',
                      },
                      'actions': <Map<String, Object?>>[
                        <String, Object?>{
                          'type': 'property',
                          'property': <String, Object?>{
                            'value': 'hidden',
                            'type': 'boolean',
                          },
                          'state': true,
                        },
                      ],
                    },
                  ],
                  'validate': <String, Object?>{
                    'custom': "if (data.begindatevaction && input) { if (new Date(input) < new Date(data.begindatevaction)) { return 'تاريخ العودة لا يمكن أن يكون أقل من تاريخ بداية الإجازة'; } } return true;",
                  },
                },
                <String, Object?>{
                  'type': 'number',
                  'key': 'vacationdays',
                  'label': 'عدد الأيام',
                  'disabled': true,
                  'calculateValue': "if (data.begindatevaction && data.Vationreturn) { const start = moment(data.begindatevaction).startOf('day'); const end = moment(data.Vationreturn).startOf('day'); value = end.isBefore(start) ? 0 : end.diff(start, 'days') + 1; } else { value = 0; }",
                },
                <String, Object?>{
                  'type': 'radio',
                  'key': 'tickets',
                  'label': 'طلب تذكرة',
                  'inline': true,
                  'values': <Map<String, Object?>>[
                    <String, Object?>{'label': 'By company', 'value': '1'},
                    <String, Object?>{'label': 'Cash', 'value': '2'},
                  ],
                  'validate': <String, Object?>{'json': ''},
                },
                <String, Object?>{
                  'type': 'number',
                  'key': 'total',
                  'label': 'إجمالي العهدة',
                  'logic': <Map<String, Object?>>[
                    <String, Object?>{
                      'name': 'sum',
                      'trigger': <String, Object?>{
                        'type': 'json',
                        'json': <String, Object?>{
                          '_round': <Object?>[
                            <String, Object?>{
                              'reduce': <Object?>[
                                <String, Object?>{'var': 'row.dataGrid'},
                                <String, Object?>{
                                  '+': <Object?>[
                                    <String, Object?>{
                                      '+': <String, Object?>{
                                        'var': 'current.value',
                                      },
                                    },
                                    <String, Object?>{'var': 'accumulator'},
                                  ],
                                },
                                0,
                              ],
                            },
                            2,
                          ],
                        },
                      },
                      'actions': <Object?>[],
                    },
                  ],
                },
              ],
            },
          ],
        });

        final controller = FormioController(
          schema: leaveSchema,
          initialData: const <String, Object?>{
            'dataGrid': <Map<String, Object?>>[
              <String, Object?>{'value': '120.555'},
              <String, Object?>{'value': '79.445'},
            ],
          },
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

        // Panel uses `title` ('بيانات الموظف') rather than generic `label` ('Panel').
        expect(find.text('بيانات الموظف'), findsOneWidget);
        expect(find.text('Panel'), findsNothing);

        // JSONLogic `_round` + `reduce` over `row.dataGrid` computed `200`.
        expect(controller.getValue('total').toString(), equals('200'));

        // Return date starts hidden via initial `hidden: true`.
        expect(find.text('تاريخ العودة'), findsNothing);

        // Open inline anchored dropdown, search, and pick 'سنوية' with ZERO false pattern error!
        await tester.tap(find.text(FormioLocalizations.en.selectPlaceholder));
        await tester.pumpAndSettle();
        expect(find.text('سنوية'), findsOneWidget);
        await tester.tap(find.text('سنوية'));
        await tester.pumpAndSettle();

        expect(controller.stateOf('vactiontype').value, equals('1'));
        expect(controller.stateOf('vactiontype').errorText, isNull);

        // Tap inline radio option with ZERO false pattern error.
        await tester.tap(find.text('By company'));
        await tester.pumpAndSettle();
        expect(controller.stateOf('tickets').value, equals('1'));
        expect(controller.stateOf('tickets').errorText, isNull);

        // Picking start date dynamically triggers Form.io `logic` to unhide `تاريخ العودة`!
        controller.setValue('begindatevaction', '2026-12-24T08:00:00.000Z');
        await tester.pumpAndSettle();
        expect(find.text('تاريخ العودة'), findsOneWidget);

        // Setting return date earlier than start date triggers JS `new Date(input) < new Date(...)` error!
        controller.setValue('Vationreturn', '2026-12-20T08:00:00.000Z');
        await tester.pumpAndSettle();
        expect(
          controller.stateOf('Vationreturn').errorText,
          contains('تاريخ العودة لا يمكن أن يكون أقل'),
        );

        // Valid return date clears error and computes 5 vacation days.
        controller.setValue('Vationreturn', '2026-12-28T08:00:00.000Z');
        await tester.pumpAndSettle();
        expect(controller.stateOf('Vationreturn').errorText, isNull);
        expect(controller.getValue('vacationdays'), equals(5));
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

    testWidgets(
      'strips HTML icon affixes, renders textfield widget.type=calendar, wraps long disabled text, and omits fake 0 hint on unset numbers',
      (tester) async {
        final schema = FormioSchema.fromJson(const <String, Object?>{
          'components': <Map<String, Object?>>[
            <String, Object?>{
              'type': 'textfield',
              'key': 'department',
              'label': 'department',
              'disabled': true,
            },
            <String, Object?>{
              'type': 'textfield',
              'key': 'JobTitle',
              'label': 'Job Desc',
              'disabled': true,
              'suffix': '<i ref="icon" class="fa fa-calendar" style=""></i>',
            },
            <String, Object?>{
              'type': 'textfield',
              'key': 'enrollmentdate',
              'label': 'Join Date',
              'disabled': true,
              'widget': <String, Object?>{
                'type': 'calendar',
                'format': 'yyyy-MM-dd hh:mm a',
              },
              'suffix': '<i ref="icon" class="fa fa-calendar" style=""></i>',
            },
            <String, Object?>{
              'type': 'number',
              'key': 'extraday',
              'label': 'Extra Days',
              'disabled': true,
            },
          ],
        });

        final controller = FormioController(
          schema: schema,
          initialData: const <String, Object?>{
            'department':
                'Human Resources Management and Information Technology',
            'JobTitle': 'مدير إدارة تقنية المعلومات',
            'enrollmentdate': '2017-12-30',
          },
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

        // Raw HTML icon tag is never rendered as text and maps to a real icon.
        expect(find.textContaining('<i'), findsNothing);
        expect(find.text('مدير إدارة تقنية المعلومات'), findsOneWidget);
        expect(find.text('2017-12-30'), findsOneWidget);
        expect(find.byIcon(Icons.calendar_today_outlined), findsNWidgets(2));

        // Disabled long text wraps up to 3 lines instead of clipping at 1 line.
        final textFields = tester
            .widgetList<TextField>(find.byType(TextField))
            .toList(growable: false);
        expect(textFields[0].maxLines, equals(3));

        // Unset number field without placeholder has null hintText (no fake '0').
        expect(textFields.last.decoration?.hintText, isNull);
      },
    );

    testWidgets(
      'normalizes Form.io unset default sentinels (00/00/0000 day, 0 remote select, "null" select)',
      (tester) async {
        final schema = FormioSchema.fromJson(const <String, Object?>{
          'components': <Map<String, Object?>>[
            <String, Object?>{
              'type': 'day',
              'key': 'legacyDay',
              'label': 'Legacy Day',
              'defaultValue': '00/00/0000',
            },
            <String, Object?>{
              'type': 'select',
              'key': 'guarantorId',
              'label': 'Guarantor',
              'dataSrc': 'url',
              'defaultValue': 0,
              'data': <String, Object?>{
                'url': 'https://example.com/api/employees',
              },
            },
            <String, Object?>{
              'type': 'select',
              'key': 'storeId',
              'label': 'Store',
              'defaultValue': 'null',
            },
          ],
        });

        final controller = FormioController(schema: schema);
        addTearDown(controller.dispose);

        expect(controller.getValue('legacyDay'), isNull);
        expect(controller.getValue('guarantorId'), isNull);
        expect(controller.getValue('storeId'), isNull);

        await tester.pumpWidget(wrapApp(FormioForm(controller: controller)));
        await tester.pumpAndSettle();

        expect(find.text('00/00/0000'), findsNothing);
        expect(find.text('0'), findsNothing);
        expect(find.text('null'), findsNothing);
      },
    );

    testWidgets(
      'defers lazyLoad=true remote selects until tapped, interpolates dependent filter={{row.ProjectId}}, and hydrates DataGrid remote select columns',
      (tester) async {
        final adapter = _RecordingNetworkAdapter((url, _) async {
          if (url.startsWith('https://example.com/api/Projects')) {
            return <String, Object?>{
              'value': <Map<String, Object?>>[
                <String, Object?>{'Id': 5, 'Name': 'مشروع النخيل'},
                <String, Object?>{'Id': 9, 'Name': 'مشروع الياسمين'},
              ],
            };
          }
          if (url == 'https://example.com/api/AqdDocs?ProjectId=5') {
            return <String, Object?>{
              'value': <Map<String, Object?>>[
                <String, Object?>{'Id': 501, 'DocDetails': 'عقد النخيل #501'},
              ],
            };
          }
          if (url == 'https://example.com/api/AqdDocs?ProjectId=9') {
            return <String, Object?>{
              'value': <Map<String, Object?>>[
                <String, Object?>{'Id': 901, 'DocDetails': 'عقد الياسمين #901'},
              ],
            };
          }
          if (url == 'https://example.com/api/Customers') {
            return <String, Object?>{
              'value': <Map<String, Object?>>[
                <String, Object?>{'Id': 77, 'Name': 'شركة المدار'},
              ],
            };
          }
          if (url == 'https://example.com/api/Departments') {
            return <String, Object?>{
              'value': <Map<String, Object?>>[
                <String, Object?>{'Id': 12, 'Name': 'إدارة الأملاك'},
              ],
            };
          }
          return const <Object?>[];
        });

        final schema = FormioSchema.fromJson(const <String, Object?>{
          'components': <Map<String, Object?>>[
            <String, Object?>{
              'type': 'select',
              'key': 'ProjectId',
              'label': 'المشروع',
              'dataSrc': 'url',
              'lazyLoad': false,
              'selectValues': 'value',
              'valueProperty': 'Id',
              'template': '<span>{{ item.Name }}</span>',
              'data': <String, Object?>{
                'url': 'https://example.com/api/Projects',
              },
            },
            <String, Object?>{
              'type': 'select',
              'key': 'Aqdname',
              'label': 'العقد',
              'dataSrc': 'url',
              'lazyLoad': true,
              'clearOnRefresh': true,
              'filter': 'ProjectId={{row.ProjectId}}',
              'selectValues': 'value',
              'valueProperty': 'Id',
              'template': '<span>{{ item.DocDetails }}</span>',
              'data': <String, Object?>{
                'url': 'https://example.com/api/AqdDocs',
              },
            },
            <String, Object?>{
              'type': 'select',
              'key': 'custmername',
              'label': 'المستأجر',
              'dataSrc': 'url',
              'lazyLoad': true,
              'selectValues': 'value',
              'valueProperty': 'Id',
              'template': '<span>{{ item.Name }}</span>',
              'data': <String, Object?>{
                'url': 'https://example.com/api/Customers',
              },
            },
            <String, Object?>{
              'type': 'datagrid',
              'key': 'handoverRows',
              'label': 'التسليم',
              'components': <Map<String, Object?>>[
                <String, Object?>{
                  'type': 'select',
                  'key': 'deptId',
                  'label': 'الإدارة',
                  'dataSrc': 'url',
                  'lazyLoad': true,
                  'selectValues': 'value',
                  'valueProperty': 'Id',
                  'template': '<span>{{ item.Name }}</span>',
                  'data': <String, Object?>{
                    'url': 'https://example.com/api/Departments',
                  },
                },
              ],
            },
          ],
        });

        final controller = FormioController(
          schema: schema,
          networkAdapter: adapter,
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

        // Only eager `ProjectId` fetched on open — zero eager calls for lazy selects!
        expect(
          adapter.requestedUrls,
          equals(<String>['https://example.com/api/Projects']),
        );

        // Select ProjectId = 5 ("مشروع النخيل")
        final placeholders = find.text(
          FormioLocalizations.en.selectPlaceholder,
        );
        await tester.tap(placeholders.at(0));
        await tester.pumpAndSettle();
        await tester.tap(find.text('مشروع النخيل'));
        await tester.pumpAndSettle();
        expect(controller.getValue('ProjectId'), equals(5));

        // Tap lazy `العقد` -> fetches filtered `?ProjectId=5` on demand and populates!
        await tester.tap(
          find.text(FormioLocalizations.en.selectPlaceholder).at(0),
        );
        await tester.pumpAndSettle();
        expect(
          adapter.requestedUrls.contains(
            'https://example.com/api/AqdDocs?ProjectId=5',
          ),
          isTrue,
        );
        await tester.tap(find.text('عقد النخيل #501'));
        await tester.pumpAndSettle();
        expect(controller.getValue('Aqdname'), equals(501));

        // Changing ProjectId to 9 clears & invalidates Aqdname (`clearOnRefresh: true`)
        controller.setValue('ProjectId', 9);
        await tester.pumpAndSettle();
        expect(controller.getValue('Aqdname'), isNull);

        await tester.tap(
          find.text(FormioLocalizations.en.selectPlaceholder).at(0),
        );
        await tester.pumpAndSettle();
        expect(
          adapter.requestedUrls.contains(
            'https://example.com/api/AqdDocs?ProjectId=9',
          ),
          isTrue,
        );
        await tester.tap(find.text('عقد الياسمين #901'));
        await tester.pumpAndSettle();
        expect(controller.getValue('Aqdname'), equals(901));

        // Tap DataGrid lazy remote select column -> loads Departments without polluting root keys!
        await tester.tap(
          find.text(FormioLocalizations.en.selectPlaceholder).last,
        );
        await tester.pumpAndSettle();
        expect(
          adapter.requestedUrls.contains('https://example.com/api/Departments'),
          isTrue,
        );
        await tester.tap(find.text('إدارة الأملاك'));
        await tester.pumpAndSettle();
        expect(controller.toSubmissionMap().containsKey('deptId'), isFalse);
        final rows = controller.getValue('handoverRows')! as List<Object?>;
        expect((rows.first! as Map<Object?, Object?>)['deptId'], equals(12));
      },
    );

    testWidgets(
      'readOnly mode skips unset remote selects, hydrates populated lazy selects, renders clickable clean file tiles without 0 B, and computes null totals in viewer',
      (tester) async {
        final networkAdapter = _RecordingNetworkAdapter((url, _) async {
          if (url == 'https://example.com/api/Projects') {
            return <String, Object?>{
              'value': <Map<String, Object?>>[
                <String, Object?>{'Id': 5, 'Name': 'مجمع دلمون'},
              ],
            };
          }
          if (url == 'https://example.com/api/UnusedCustomers') {
            return <String, Object?>{
              'value': <Map<String, Object?>>[
                <String, Object?>{'Id': 1, 'Name': 'Unused'},
              ],
            };
          }
          return const <Object?>[];
        });
        final fileAdapter = _RecordingFileAdapter();

        final schema = FormioSchema.fromJson(const <String, Object?>{
          'components': <Map<String, Object?>>[
            <String, Object?>{
              'type': 'select',
              'key': 'ProjectId',
              'label': 'المشروع',
              'dataSrc': 'url',
              'lazyLoad': true,
              'selectValues': 'value',
              'valueProperty': 'Id',
              'template': '<span>{{ item.Name }}</span>',
              'data': <String, Object?>{
                'url': 'https://example.com/api/Projects',
              },
            },
            <String, Object?>{
              'type': 'select',
              'key': 'UnusedCustomerId',
              'label': 'العميل',
              'dataSrc': 'url',
              'lazyLoad': false,
              'selectValues': 'value',
              'valueProperty': 'Id',
              'template': '<span>{{ item.Name }}</span>',
              'data': <String, Object?>{
                'url': 'https://example.com/api/UnusedCustomers',
              },
            },
            <String, Object?>{
              'type': 'file',
              'key': 'contractAttach',
              'label': 'مرفق العقد',
            },
            <String, Object?>{
              'type': 'datagrid',
              'key': 'dataGrid',
              'label': 'البنود',
              'components': <Map<String, Object?>>[
                <String, Object?>{
                  'type': 'textfield',
                  'key': 'value',
                  'label': 'القيمة',
                },
              ],
            },
            <String, Object?>{
              'type': 'number',
              'key': 'total',
              'label': 'الاجمالي',
              'disabled': true,
              'calculateValue': 'var sum=0; if(row.dataGrid&&row.dataGrid.length>0) for(var i=0;i<row.dataGrid.length;i++){ sum+=row.dataGrid[i].value?+row.dataGrid[i].value:0; } value=sum;',
            },
          ],
        });

        final submissionData = <String, Object?>{
          'ProjectId': 5,
          'contractAttach': <Map<String, Object?>>[
            <String, Object?>{
              'path': r'/myfiles/files/upload/1/202643230112500$$عقد_محمد_العزب.pdf',
            },
          ],
          'dataGrid': <Map<String, Object?>>[
            <String, Object?>{'value': '1,737.83'},
          ],
          'total': null,
        };

        final controller = FormioController(
          schema: schema,
          initialData: submissionData,
          readOnly: true,
          networkAdapter: networkAdapter,
        );
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          wrapApp(
            SingleChildScrollView(
              child: Column(
                children: <Widget>[
                  FormioForm(
                    controller: controller,
                    fileAdapter: fileAdapter,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                  ),
                  FormioSubmissionViewer(data: submissionData, schema: schema),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Only populated `ProjectId` was fetched; unset `UnusedCustomerId` was skipped in readOnly mode!
        expect(
          networkAdapter.requestedUrls,
          equals(<String>['https://example.com/api/Projects']),
        );
        expect(find.text('مجمع دلمون'), findsWidgets);

        // Server `$$` prefix stripped, no `0 B` subtitle shown, and tapping opens the file!
        expect(find.text('عقد_محمد_العزب.pdf'), findsWidgets);
        expect(find.text('0 B'), findsNothing);
        await tester.tap(find.text('عقد_محمد_العزب.pdf').first);
        await tester.pumpAndSettle();
        expect(fileAdapter.openedFiles, hasLength(1));
        expect(
          fileAdapter.openedFiles.single.url,
          r'/myfiles/files/upload/1/202643230112500$$عقد_محمد_العزب.pdf',
        );

        // Both FormioForm(readOnly: true) and FormioSubmissionViewer computed `1,737.83` from null `total`!
        expect(find.text('1,737.83'), findsWidgets);
      },
    );

    testWidgets('viewer resolves chained string-currency calculateValue without concatenation '
        'and anchored select unmounts safely while open', (tester) async {
      expect(
        FormioFileData.cleanFileName(
          r'https://cdn.example.com/docs/invoice_2026.pdf?sig=a$$b#page=1',
        ),
        equals('invoice_2026.pdf'),
      );
      expect(
        FormioFileData.cleanFileName(
          r'/uploads/20260099$$signed_agreement.pdf?download=1',
        ),
        equals('signed_agreement.pdf'),
      );

      final calcSchema = FormioSchema.fromJson(const <String, Object?>{
        'components': <Map<String, Object?>>[
          <String, Object?>{
            'type': 'currency',
            'key': 'subtotal',
            'label': 'Subtotal',
            'currency': 'SAR',
          },
          <String, Object?>{
            'type': 'currency',
            'key': 'vatAmount',
            'label': 'VAT',
            'currency': 'SAR',
            'calculateValue': 'value = data.subtotal * 0.15;',
          },
          <String, Object?>{
            'type': 'currency',
            'key': 'grandTotal',
            'label': 'Grand Total',
            'currency': 'SAR',
            'calculateValue': 'value = data.subtotal + data.vatAmount;',
          },
          <String, Object?>{
            'type': 'select',
            'key': 'tier',
            'label': 'Tier',
            'values': <Map<String, Object?>>[
              <String, Object?>{'label': 'Standard', 'value': 'std'},
              <String, Object?>{'label': 'Enterprise', 'value': 'ent'},
            ],
          },
        ],
      });

      await tester.pumpWidget(
        wrapApp(
          Column(
            children: <Widget>[
              FormioSubmissionViewer(
                schema: calcSchema,
                showCurrencyInWords: true,
                data: const <String, Object?>{
                  'subtotal': '3,751.50',
                  'vatAmount': null,
                  'grandTotal': null,
                },
              ),
              Expanded(child: FormioForm(schema: calcSchema)),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('562.73 SAR'), findsOneWidget);
      expect(find.text('4,314.23 SAR'), findsOneWidget);
      expect(
        find.textContaining('Four Thousand Three Hundred Fourteen'),
        findsOneWidget,
      );

      // Open anchored dropdown and immediately unmount the entire widget tree.
      await tester.tap(find.text('Select an option'));
      await tester.pumpAndSettle();
      expect(find.text('Enterprise'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    });

    testWidgets(
      'viewer resolves chained string-currency calculateValue without concatenation '
      'and anchored select unmounts safely while open',
      (tester) async {
        expect(
          FormioFileData.cleanFileName(
            r'https://cdn.example.com/docs/invoice_2026.pdf?sig=a$$b#page=1',
          ),
          equals('invoice_2026.pdf'),
        );
        expect(
          FormioFileData.cleanFileName(
            r'/uploads/20260099$$signed_agreement.pdf?download=1',
          ),
          equals('signed_agreement.pdf'),
        );

        final calcSchema = FormioSchema.fromJson(const <String, Object?>{
          'components': <Map<String, Object?>>[
            <String, Object?>{
              'type': 'currency',
              'key': 'subtotal',
              'label': 'Subtotal',
              'currency': 'SAR',
            },
            <String, Object?>{
              'type': 'currency',
              'key': 'vatAmount',
              'label': 'VAT',
              'currency': 'SAR',
              'calculateValue': 'value = data.subtotal * 0.15;',
            },
            <String, Object?>{
              'type': 'currency',
              'key': 'grandTotal',
              'label': 'Grand Total',
              'currency': 'SAR',
              'calculateValue': 'value = data.subtotal + data.vatAmount;',
            },
            <String, Object?>{
              'type': 'select',
              'key': 'tier',
              'label': 'Tier',
              'values': <Map<String, Object?>>[
                <String, Object?>{'label': 'Standard', 'value': 'std'},
                <String, Object?>{'label': 'Enterprise', 'value': 'ent'},
              ],
            },
          ],
        });

        await tester.pumpWidget(
          wrapApp(
            Column(
              children: <Widget>[
                FormioSubmissionViewer(
                  schema: calcSchema,
                  showCurrencyInWords: true,
                  data: const <String, Object?>{
                    'subtotal': '3,751.50',
                    'vatAmount': null,
                    'grandTotal': null,
                  },
                ),
                Expanded(child: FormioForm(schema: calcSchema)),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('562.73 SAR'), findsOneWidget);
        expect(find.text('4,314.23 SAR'), findsOneWidget);
        expect(
          find.textContaining('Four Thousand Three Hundred Fourteen'),
          findsOneWidget,
        );

        // Open anchored dropdown and immediately unmount the entire widget tree.
        await tester.tap(find.text('Select an option'));
        await tester.pumpAndSettle();
        expect(find.text('Enterprise'), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      },
    );
  });
}
