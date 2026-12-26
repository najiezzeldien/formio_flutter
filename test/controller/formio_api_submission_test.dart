import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:formio_kit/formio_kit.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('1. FormioDecimalSerialization modes', () {
    late FormioSchema financialSchema;

    setUp(() {
      financialSchema = FormioSchema.fromJson(const <String, Object?>{
        'components': <Map<String, Object?>>[
          <String, Object?>{
            'type': 'number',
            'key': 'quantity',
            'defaultValue': 3,
          },
          <String, Object?>{
            'type': 'number',
            'key': 'weightKg',
            'defaultValue': '12.75',
          },
          <String, Object?>{
            'type': 'number',
            'key': 'snowflakeId',
            'defaultValue': '9007199254740993',
          },
          <String, Object?>{
            'type': 'currency',
            'key': 'amountSar',
            'currency': 'SAR',
            'defaultValue': '1250.50',
          },
          <String, Object?>{
            'type': 'currency',
            'key': 'vatSar',
            'currency': 'SAR',
            'calculateValue': 'value = data.amountSar * 0.15;',
          },
          <String, Object?>{
            'type': 'currency',
            'key': 'walletLyd',
            'currency': 'LYD',
            'calculateValue': 'value = 10 / 3;',
          },
          <String, Object?>{
            'type': 'datagrid',
            'key': 'lineItems',
            'components': <Map<String, Object?>>[
              <String, Object?>{'type': 'number', 'key': 'hours'},
              <String, Object?>{
                'type': 'currency',
                'key': 'rate',
                'currency': 'SAR',
              },
            ],
          },
        ],
      });
    });

    test('exactString keeps decimals and currencies as exact strings while '
        'emitting safe integers as int', () {
      final controller = FormioController(
        schema: financialSchema,
        initialData: const <String, Object?>{
          'lineItems': <Map<String, Object?>>[
            <String, Object?>{'hours': '2.5', 'rate': '400.25'},
          ],
        },
      );
      addTearDown(controller.dispose);

      final out = controller.toSubmissionMap();
      expect(out['quantity'], isA<int>().having((v) => v, 'val', 3));
      expect(out['weightKg'], equals('12.75'));
      expect(out['snowflakeId'], equals('9007199254740993'));
      expect(out['amountSar'], equals('1250.50'));
      expect(out['vatSar'], equals('187.58'));
      expect(out['walletLyd'], equals('3.333'));

      final rows = out['lineItems']! as List<Map<String, Object?>>;
      expect(rows.single['hours'], equals('2.5'));
      expect(rows.single['rate'], equals('400.25'));
    });

    test('numbersOnly converts plain numbers to num while protecting currency '
        'fields as exact base-10 strings (including DataGrid cells)', () {
      final controller = FormioController(
        schema: financialSchema,
        decimalSerialization: FormioDecimalSerialization.numbersOnly,
        initialData: const <String, Object?>{
          'lineItems': <Map<String, Object?>>[
            <String, Object?>{'hours': '2.5', 'rate': '400.25'},
          ],
        },
      );
      addTearDown(controller.dispose);

      final out = controller.toSubmissionMap();
      expect(out['quantity'], isA<int>().having((v) => v, 'val', 3));
      expect(out['weightKg'], isA<double>().having((v) => v, 'val', 12.75));
      // >53-bit integer stays exact String so JS/WASM never loses precision:
      expect(out['snowflakeId'], equals('9007199254740993'));
      // Currencies stay exact strings:
      expect(out['amountSar'], isA<String>().having((v) => v, 'v', '1250.50'));
      expect(out['vatSar'], isA<String>().having((v) => v, 'v', '187.58'));
      expect(out['walletLyd'], isA<String>().having((v) => v, 'v', '3.333'));

      final rows = out['lineItems']! as List<Map<String, Object?>>;
      expect(rows.single['hours'], isA<double>().having((v) => v, 'v', 2.5));
      expect(
        rows.single['rate'],
        isA<String>().having((v) => v, 'v', '400.25'),
      );
    });

    test('jsonNumber emits both number and currency fields as JSON num while '
        'preserving >53-bit integers', () {
      final controller = FormioController(
        schema: financialSchema,
        initialData: const <String, Object?>{
          'lineItems': <Map<String, Object?>>[
            <String, Object?>{'hours': '4', 'rate': '400.25'},
          ],
        },
      );
      addTearDown(controller.dispose);

      final out = controller.toSubmissionMap(
        decimalSerialization: FormioDecimalSerialization.jsonNumber,
      );
      expect(out['quantity'], isA<int>().having((v) => v, 'val', 3));
      expect(out['weightKg'], isA<double>().having((v) => v, 'val', 12.75));
      expect(out['snowflakeId'], equals('9007199254740993'));
      expect(out['amountSar'], isA<double>().having((v) => v, 'val', 1250.5));
      expect(out['vatSar'], isA<double>().having((v) => v, 'val', 187.58));
      expect(out['walletLyd'], isA<double>().having((v) => v, 'val', 3.333));

      final rows = out['lineItems']! as List<Map<String, Object?>>;
      expect(rows.single['hours'], isA<int>().having((v) => v, 'v', 4));
      expect(rows.single['rate'], isA<double>().having((v) => v, 'v', 400.25));
    });
  });

  group('2. Server-side validation error injection (HTTP 422 / 400)', () {
    test('normalizes direct, data-prefixed, and nested grid error keys, syncs '
        'duplicate keys, and clears on edit or clearErrors()', () {
      final schema = FormioSchema.fromJson(const <String, Object?>{
        'components': <Map<String, Object?>>[
          <String, Object?>{
            'type': 'email',
            'key': 'workEmail',
            'label': 'Work Email (Header)',
          },
          <String, Object?>{
            'type': 'email',
            'key': 'workEmail',
            'label': 'Work Email (Mirror)',
          },
          <String, Object?>{
            'type': 'textfield',
            'key': 'nationalId',
            'label': 'National ID',
          },
          <String, Object?>{
            'type': 'datagrid',
            'key': 'items',
            'components': <Map<String, Object?>>[
              <String, Object?>{'type': 'number', 'key': 'qty'},
            ],
          },
        ],
      });

      final controller = FormioController(
        schema: schema,
        initialData: const <String, Object?>{
          'workEmail': 'ops@company.sa',
          'nationalId': '1010101010',
        },
      );
      addTearDown(controller.dispose);

      controller.setFieldErrors(const <String, String>{
        'data.workEmail': 'Email already exists.',
        'items[0].qty': 'Row 1 stock exceeded.',
        'data.items.1.qty': 'Row 2 warehouse closed.',
      }, autoScrollToFirstError: false);

      expect(
        controller.stateOf('workEmail').errorText,
        equals('Email already exists.'),
      );
      expect(
        controller.nodeStateOf(schema.components[0]).errorText,
        equals('Email already exists.'),
      );
      expect(
        controller.nodeStateOf(schema.components[1]).errorText,
        equals('Email already exists.'),
      );
      expect(
        controller.stateOf('items').errorText,
        equals('Row 1 stock exceeded.\nRow 2 warehouse closed.'),
      );

      // Editing workEmail clears the server error via live re-validation.
      controller.setValue('workEmail', 'new.ops@company.sa');
      expect(controller.stateOf('workEmail').errorText, isNull);

      controller.setFieldError('nationalId', 'Duplicate National ID');
      expect(
        controller.stateOf('nationalId').errorText,
        equals('Duplicate National ID'),
      );

      controller.clearErrors();
      expect(controller.stateOf('nationalId').errorText, isNull);
      expect(controller.stateOf('items').errorText, isNull);
    });

    testWidgets('setFieldErrors jumps Wizard to offending page without '
        'clobbering sibling server errors', (tester) async {
      final wizardSchema = FormioSchema.fromJson(const <String, Object?>{
        'display': 'wizard',
        'components': <Map<String, Object?>>[
          <String, Object?>{
            'type': 'panel',
            'key': 'p1',
            'title': 'Step One',
            'components': <Map<String, Object?>>[
              <String, Object?>{
                'type': 'email',
                'key': 'workEmail',
                'label': 'Work Email',
                'validate': <String, Object?>{'required': true},
              },
            ],
          },
          <String, Object?>{
            'type': 'panel',
            'key': 'p2',
            'title': 'Step Two',
            'components': <Map<String, Object?>>[
              <String, Object?>{
                'type': 'textfield',
                'key': 'iban',
                'label': 'IBAN',
                'validate': <String, Object?>{'required': true},
              },
            ],
          },
        ],
      });

      final controller = FormioController(
        schema: wizardSchema,
        initialData: const <String, Object?>{
          'workEmail': 'user@company.sa',
          'iban': 'SA0380000000608010167519',
        },
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: FormioForm(controller: controller)),
        ),
      );
      await tester.pumpAndSettle();

      // Advance to Step 2.
      expect(controller.nextWizardStep(), isTrue);
      await tester.pumpAndSettle();
      expect(controller.currentWizardStep, equals(1));

      // Server returns 422 on workEmail (Step 1) and iban (Step 2).
      controller.setFieldErrors(const <String, String>{
        'data.workEmail': 'Email already registered on server.',
        'iban': 'IBAN checksum rejected by bank gateway.',
      });
      await tester.pumpAndSettle();

      expect(controller.currentWizardStep, equals(0));
      expect(find.text('Email already registered on server.'), findsOneWidget);
      expect(
        controller.stateOf('iban').errorText,
        equals('IBAN checksum rejected by bank gateway.'),
      );
    });
  });

  group('3. persistent, includeNulls, excludeKeys & valueTransformer', () {
    test(
      'omits persistent: false and client-only fields from outbound maps '
      'while keeping them live in expressions, validation, and localization',
      () {
        final baseSchema = FormioSchema.fromJson(const <String, Object?>{
          'components': <Map<String, Object?>>[
            <String, Object?>{
              'type': 'password',
              'key': 'password',
              'label': 'Password',
              'validate': <String, Object?>{'required': true},
            },
            <String, Object?>{
              'type': 'password',
              'key': 'confirmPassword',
              'label': 'Confirm Password',
              'persistent': 'client-only',
              'validate': <String, Object?>{
                'required': true,
                'custom': "valid = (input === data.password) ? true : 'Passwords must match';",
              },
            },
            <String, Object?>{
              'type': 'checkbox',
              'key': 'showNotes',
              'label': 'Add Optional Notes',
              'persistent': false,
              'defaultValue': true,
            },
            <String, Object?>{
              'type': 'textfield',
              'key': 'notes',
              'label': 'Notes',
              'conditional': <String, Object?>{
                'show': true,
                'when': 'showNotes',
                'eq': 'true',
              },
            },
            <String, Object?>{
              'type': 'textfield',
              'key': 'middleName',
              'label': 'Middle Name',
            },
            <String, Object?>{
              'type': 'datagrid',
              'key': 'rows',
              'components': <Map<String, Object?>>[
                <String, Object?>{'type': 'textfield', 'key': 'code'},
                <String, Object?>{
                  'type': 'textfield',
                  'key': 'uiPreview',
                  'persistent': 'client-only',
                },
                <String, Object?>{'type': 'textfield', 'key': 'internalTag'},
              ],
            },
          ],
        });

        final controller = FormioController(
          schema: baseSchema,
          initialData: const <String, Object?>{
            'password': 'Secret#2026',
            'confirmPassword': 'WrongPassword',
            'notes': '  Urgent delivery  ',
            'rows': <Map<String, Object?>>[
              <String, Object?>{
                'code': 'SKU-1',
                'uiPreview': 'Preview text',
                'internalTag': 'DROP-ME',
              },
            ],
          },
        );
        addTearDown(controller.dispose);

        expect(
          baseSchema.components[1].persistence,
          equals(FormioPersistenceMode.clientOnly),
        );
        expect(
          baseSchema.components[2].persistence,
          equals(FormioPersistenceMode.none),
        );

        // Client-only showNotes drives conditional visibility of notes:
        expect(controller.stateOf('notes').isVisible, isTrue);

        // Cross-field validation sees confirmPassword vs password:
        final invalid = controller.validateAll(autoScrollToFirstError: false);
        expect(invalid.isValid, isFalse);
        expect(
          invalid.fieldErrors['confirmPassword'],
          equals('Passwords must match'),
        );

        // Fix confirmPassword and verify runtime schema localization keeps it:
        controller.setValue('confirmPassword', 'Secret#2026');
        controller.updateSchema(
          baseSchema.localize(const <String, String>{
            'Password': 'كلمة المرور',
          }),
        );
        expect(
          controller.validateAll(autoScrollToFirstError: false).isValid,
          isTrue,
        );

        // Outbound submission omits confirmPassword, showNotes, and grid uiPreview:
        final clean = controller.toSubmissionMap(
          excludeKeys: const <String>{'rows.internalTag'},
          valueTransformer: (key, val, _) => val is String ? val.trim() : val,
        );
        expect(clean.containsKey('confirmPassword'), isFalse);
        expect(clean.containsKey('showNotes'), isFalse);
        expect(clean.containsKey('middleName'), isFalse);
        expect(clean['password'], equals('Secret#2026'));
        expect(clean['notes'], equals('Urgent delivery'));
        final gridRows = clean['rows']! as List<Map<String, Object?>>;
        expect(gridRows.single, equals(<String, Object?>{'code': 'SKU-1'}));

        // PATCH mode with includeNulls: true includes unset middleName as null
        // while still excluding non-persistent fields:
        final patchPayload = controller.toSubmissionMap(includeNulls: true);
        expect(patchPayload.containsKey('middleName'), isTrue);
        expect(patchPayload['middleName'], isNull);
        expect(patchPayload.containsKey('confirmPassword'), isFalse);

        // Explicit includeNonPersistent: true includes client-only fields:
        final fullClientMap = controller.toSubmissionMap(
          includeNonPersistent: true,
        );
        expect(fullClientMap['confirmPassword'], equals('Secret#2026'));
        expect(fullClientMap['showNotes'], isTrue);
      },
    );
  });

  group('4. Async onSubmit, loading spinner, and double-submit lock', () {
    testWidgets('locks submit button, shows progress spinner, ignores '
        'duplicate taps, and recovers on completion', (tester) async {
      final completer = Completer<void>();
      var submitCount = 0;

      final schema = FormioSchema.fromJson(const <String, Object?>{
        'components': <Map<String, Object?>>[
          <String, Object?>{
            'type': 'textfield',
            'key': 'title',
            'label': 'Title',
            'defaultValue': 'Q4 Procurement',
          },
          <String, Object?>{
            'type': 'button',
            'key': 'submit',
            'action': 'submit',
            'label': 'Send to API',
          },
        ],
      });

      final controller = FormioController(schema: schema);
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FormioForm(
              controller: controller,
              onSubmit: (data) async {
                submitCount++;
                await completer.future;
              },
            ),
          ),
        ),
      );

      expect(controller.isSubmitting, isFalse);
      expect(find.byType(CircularProgressIndicator), findsNothing);

      await tester.tap(find.text('Send to API'));
      await tester.pump();

      expect(controller.isSubmitting, isTrue);
      expect(submitCount, equals(1));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      // Second tap while Future is in flight MUST be ignored:
      await tester.tap(find.text('Send to API'), warnIfMissed: false);
      await tester.pump();
      expect(submitCount, equals(1));

      completer.complete();
      await tester.pumpAndSettle();

      expect(controller.isSubmitting, isFalse);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    test('controller.submit unlocks isSubmitting in finally when async '
        'callback throws', () async {
      final controller = FormioController(
        schema: FormioSchema.fromJson(const <String, Object?>{
          'components': <Map<String, Object?>>[
            <String, Object?>{
              'type': 'textfield',
              'key': 'name',
              'defaultValue': 'Naji',
            },
          ],
        }),
      );
      addTearDown(controller.dispose);

      await expectLater(
        () => controller.submit(
          onValidSubmit: (_) async {
            expect(controller.isSubmitting, isTrue);
            throw StateError('Simulated 503 Gateway Timeout');
          },
        ),
        throwsA(isA<StateError>()),
      );

      expect(controller.isSubmitting, isFalse);
    });
  });

  group('5. Official Form.io Server submission envelope', () {
    test('toFormioSubmission wraps sanitized data, state, and metadata', () {
      final controller = FormioController(
        schema: FormioSchema.fromJson(const <String, Object?>{
          'components': <Map<String, Object?>>[
            <String, Object?>{
              'type': 'textfield',
              'key': 'vendor',
              'defaultValue': 'Acme Corp',
            },
            <String, Object?>{
              'type': 'currency',
              'key': 'total',
              'currency': 'SAR',
              'defaultValue': '500.75',
            },
            <String, Object?>{
              'type': 'textfield',
              'key': 'clientScratch',
              'persistent': 'client-only',
              'defaultValue': 'ignore',
            },
          ],
        }),
      );
      addTearDown(controller.dispose);

      final envelope = controller.toFormioSubmission(
        state: 'submitted',
        decimalSerialization: FormioDecimalSerialization.jsonNumber,
        metadata: const <String, Object?>{
          'timezone': 'Asia/Riyadh',
          'source': 'formio_kit',
        },
      );

      expect(envelope['state'], equals('submitted'));
      expect(
        envelope['metadata'],
        equals(const <String, Object?>{
          'timezone': 'Asia/Riyadh',
          'source': 'formio_kit',
        }),
      );
      final data = envelope['data']! as Map<String, Object?>;
      expect(data['vendor'], equals('Acme Corp'));
      expect(data['total'], isA<double>().having((v) => v, 'val', 500.75));
      expect(data.containsKey('clientScratch'), isFalse);
    });

    testWidgets('FormioSubmissionViewer unwraps toFormioSubmission() envelopes '
        'and displays logic-unhidden fields', (tester) async {
      final schema = FormioSchema.fromJson(const <String, Object?>{
        'components': <Map<String, Object?>>[
          <String, Object?>{
            'type': 'switch',
            'key': 'urgent',
            'label': 'Urgent',
          },
          <String, Object?>{
            'type': 'textfield',
            'key': 'slaReason',
            'label': 'SLA Reason',
            'hidden': true,
            'logic': <Map<String, Object?>>[
              <String, Object?>{
                'name': 'Reveal on urgent',
                'trigger': <String, Object?>{
                  'type': 'javascript',
                  'javascript': 'result = data.urgent === true;',
                },
                'actions': <Map<String, Object?>>[
                  <String, Object?>{
                    'type': 'property',
                    'property': <String, Object?>{'value': 'hidden'},
                    'state': false,
                  },
                ],
              },
            ],
          },
          <String, Object?>{
            'type': 'currency',
            'key': 'total',
            'label': 'Total',
            'currency': 'SAR',
          },
        ],
      });

      final controller = FormioController(
        schema: schema,
        decimalSerialization: FormioDecimalSerialization.jsonNumber,
        initialData: const <String, Object?>{
          'urgent': true,
          'slaReason': 'Board approval deadline',
          'total': '1250.50',
        },
      );
      addTearDown(controller.dispose);

      final envelope = controller.toFormioSubmission(
        metadata: const <String, Object?>{'client': 'flutter'},
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FormioSubmissionViewer(
              data: envelope,
              schema: schema,
              showCurrencyInWords: true,
            ),
          ),
        ),
      );

      expect(find.text('Board approval deadline'), findsOneWidget);
      expect(find.text('1,250.50 SAR'), findsOneWidget);
    });

    testWidgets('validateAll and setFieldErrors switch active Form.io Tab to '
        'reveal invalid field on non-active tab', (tester) async {
      final tabsSchema = FormioSchema.fromJson(const <String, Object?>{
        'components': <Map<String, Object?>>[
          <String, Object?>{
            'type': 'tabs',
            'key': 'mainTabs',
            'tabs': <Map<String, Object?>>[
              <String, Object?>{
                'key': 'general',
                'label': 'General',
                'components': <Map<String, Object?>>[
                  <String, Object?>{
                    'type': 'textfield',
                    'key': 'company',
                    'label': 'Company',
                    'defaultValue': 'Acme',
                  },
                ],
              },
              <String, Object?>{
                'key': 'billing',
                'label': 'Billing',
                'components': <Map<String, Object?>>[
                  <String, Object?>{
                    'type': 'textfield',
                    'key': 'vatNumber',
                    'label': 'VAT Number',
                    'validate': <String, Object?>{'required': true},
                  },
                ],
              },
            ],
          },
        ],
      });

      final controller = FormioController(schema: tabsSchema);
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: FormioForm(controller: controller)),
        ),
      );
      await tester.pumpAndSettle();

      // Initially on Tab 0 ("General"); VAT Number is not mounted yet.
      expect(find.text('Company'), findsOneWidget);
      expect(find.text('VAT Number'), findsNothing);

      // Server injects 422 on vatNumber -> automatically switches to Tab 1!
      controller.setFieldErrors(const <String, String>{
        'data.vatNumber': 'VAT Number rejected by ZATCA.',
      });
      await tester.pumpAndSettle();

      expect(find.text('VAT Number'), findsOneWidget);
      expect(find.text('VAT Number rejected by ZATCA.'), findsOneWidget);
    });
  });
}
