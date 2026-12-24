import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoDatePicker, CupertinoSwitch, GlobalCupertinoLocalizations;
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:formio_flutter/formio_flutter.dart';
import 'package:material_ui/material_ui.dart';

const Map<String, Object?> _kitchenSinkJson = <String, Object?>{
  'components': <Map<String, Object?>>[
    <String, Object?>{
      'type': 'panel',
      'key': 'mainPanel',
      'label': 'Main',
      'components': <Map<String, Object?>>[
        <String, Object?>{
          'type': 'columns',
          'key': 'cols',
          'columns': <Map<String, Object?>>[
            <String, Object?>{
              'width': 6,
              'components': <Map<String, Object?>>[
                <String, Object?>{
                  'type': 'textfield',
                  'key': 'name',
                  'label': 'Name',
                  'validate': <String, Object?>{'required': true},
                },
              ],
            },
            <String, Object?>{
              'width': 6,
              'components': <Map<String, Object?>>[
                <String, Object?>{
                  'type': 'email',
                  'key': 'email',
                  'label': 'Email',
                },
              ],
            },
          ],
        },
        <String, Object?>{
          'type': 'number',
          'key': 'qty',
          'label': 'Qty',
          'defaultValue': 2,
        },
        <String, Object?>{
          'type': 'currency',
          'key': 'price',
          'label': 'Price',
          'currency': 'SAR',
          'defaultValue': '10.50',
        },
        <String, Object?>{
          'type': 'currency',
          'key': 'total',
          'label': 'Total',
          'currency': 'SAR',
          'disabled': true,
          'calculateValue': 'value = data.qty * data.price;',
        },
      ],
    },
    <String, Object?>{'type': 'checkbox', 'key': 'agree', 'label': 'Agree'},
    <String, Object?>{'type': 'switch', 'key': 'urgent', 'label': 'Urgent'},
    <String, Object?>{
      'type': 'radio',
      'key': 'kind',
      'label': 'Kind',
      'values': <Map<String, Object?>>[
        <String, Object?>{'label': 'A', 'value': 'a'},
        <String, Object?>{'label': 'B', 'value': 'b'},
      ],
    },
    <String, Object?>{
      'type': 'select',
      'key': 'city',
      'label': 'City',
      'data': <String, Object?>{
        'values': <Map<String, Object?>>[
          <String, Object?>{'label': 'Riyadh', 'value': 'ruh'},
          <String, Object?>{'label': 'Tripoli', 'value': 'tip'},
        ],
      },
    },
    <String, Object?>{
      'type': 'selectboxes',
      'key': 'tags',
      'label': 'Tags',
      'values': <Map<String, Object?>>[
        <String, Object?>{'label': 'X', 'value': 'x'},
      ],
    },
    <String, Object?>{'type': 'datetime', 'key': 'when', 'label': 'When'},
    <String, Object?>{'type': 'time', 'key': 'at', 'label': 'At'},
    <String, Object?>{
      'type': 'tabs',
      'key': 'tabs',
      'components': <Map<String, Object?>>[
        <String, Object?>{
          'key': 't1',
          'label': 'Tab 1',
          'components': <Map<String, Object?>>[
            <String, Object?>{'type': 'textarea', 'key': 'notes'},
          ],
        },
        <String, Object?>{
          'key': 't2',
          'label': 'Tab 2',
          'components': <Map<String, Object?>>[],
        },
      ],
    },
    <String, Object?>{
      'type': 'datagrid',
      'key': 'rows',
      'label': 'Rows',
      'components': <Map<String, Object?>>[
        <String, Object?>{'type': 'textfield', 'key': 'item', 'label': 'Item'},
      ],
    },
    <String, Object?>{
      'type': 'survey',
      'key': 'survey',
      'label': 'Survey',
      'questions': <Map<String, Object?>>[
        <String, Object?>{'label': 'Q1', 'value': 'q1'},
      ],
      'values': <Map<String, Object?>>[
        <String, Object?>{'label': 'Yes', 'value': 'y'},
      ],
    },
    <String, Object?>{'type': 'file', 'key': 'docs', 'label': 'Docs'},
    <String, Object?>{'type': 'signature', 'key': 'sig', 'label': 'Signature'},
    <String, Object?>{'type': 'content', 'key': 'note', 'html': '<p>Note</p>'},
    <String, Object?>{
      'type': 'button',
      'key': 'submit',
      'action': 'submit',
      'label': 'Send',
    },
  ],
};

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

  bool isApplePlatform() =>
      defaultTargetPlatform == TargetPlatform.iOS ||
      defaultTargetPlatform == TargetPlatform.macOS;

  testWidgets(
    'renders every component type and adapts controls on each platform',
    (tester) async {
      tester.view
        ..physicalSize = const Size(1200, 8000)
        ..devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final controller = FormioController(
        schema: FormioSchema.fromJson(_kitchenSinkJson),
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(wrapApp(FormioForm(controller: controller)));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(controller.getValue('total'), equals('21.00'));
      expect(find.text('Tab 1'), findsOneWidget);
      expect(find.text('Note'), findsOneWidget);

      if (isApplePlatform()) {
        expect(find.byType(CupertinoSwitch), findsOneWidget);
      } else {
        expect(find.byType(Switch), findsOneWidget);
      }

      await tester.tap(find.text('YYYY/MM/DD'));
      await tester.pumpAndSettle();
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        expect(find.byType(CupertinoDatePicker), findsOneWidget);
        await tester.tap(find.text(FormioLocalizations.en.doneLabel));
      } else {
        expect(find.byType(DatePickerDialog), findsOneWidget);
        await tester.tap(find.text('OK'));
      }
      await tester.pumpAndSettle();
      expect(
        controller.getValue('when').toString(),
        matches(RegExp(r'^\d{4}-\d{2}-\d{2}T')),
      );

      await tester.tap(find.text('Send'));
      await tester.pumpAndSettle();
      expect(find.text('Name is required.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant.all(),
  );

  group('Web/WASM numeric safety', () {
    test('only exposes integers exactly representable on every platform', () {
      expect(FormioDecimal.parse('9007199254740991').toSafeInt(), isNotNull);
      final huge = FormioDecimal.parse('123456789012345678901');
      expect(huge.toSafeInt(), isNull);
      expect(huge.toJsonValue(), equals('123456789012345678901'));
      expect(FormioDecimal.parse('12.50').toJsonValue(), equals('12.5'));
    });

    test('expression math keeps huge integers exact as strings', () {
      const evaluator = FormioExpressionEvaluator();
      expect(
        evaluator.evaluateExpression('a * 1000', <String, Object?>{
          'a': '123456789012345678',
        }),
        equals('123456789012345678000'),
      );
    });
  });
}
