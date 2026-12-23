import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:formio_flutter/formio_flutter.dart';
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

  group('Input widgets', () {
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
