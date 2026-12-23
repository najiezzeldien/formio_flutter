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
      home: Scaffold(body: child),
    );
  }

  group('FormioForm, Wizard, Registry & SubmissionViewer widgets', () {
    testWidgets('validates required Arabic fields and submits clean payload', (
      tester,
    ) async {
      Map<String, Object?>? submitted;
      final schema = FormioSchema.fromJson(const <String, Object?>{
        'display': 'form',
        'components': <Map<String, Object?>>[
          <String, Object?>{
            'type': 'textfield',
            'key': 'customerName',
            'label': 'اسم العميل',
            'validate': <String, Object?>{'required': true},
          },
          <String, Object?>{
            'type': 'button',
            'key': 'submit',
            'action': 'submit',
            'label': 'اعتماد',
          },
        ],
      });

      await tester.pumpWidget(
        wrapApp(
          FormioForm(schema: schema, onSubmit: (data) => submitted = data),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('اعتماد'));
      await tester.pumpAndSettle();
      expect(submitted, isNull);
      expect(find.text('حقل اسم العميل مطلوب.'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'ناجي عزالدين');
      await tester.pump();
      await tester.tap(find.text('اعتماد'));
      await tester.pumpAndSettle();

      expect(submitted, isNotNull);
      expect(submitted!['customerName'], equals('ناجي عزالدين'));
    });

    testWidgets('advances multi-step Wizard only after current step passes', (
      tester,
    ) async {
      Map<String, Object?>? submitted;
      final wizardSchema = FormioSchema.fromJson(const <String, Object?>{
        'display': 'wizard',
        'components': <Map<String, Object?>>[
          <String, Object?>{
            'type': 'panel',
            'key': 'p1',
            'title': 'Step One',
            'components': <Map<String, Object?>>[
              <String, Object?>{
                'type': 'textfield',
                'key': 'orgName',
                'label': 'Organization',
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
                'key': 'city',
                'label': 'City',
                'defaultValue': 'Riyadh',
              },
            ],
          },
        ],
      });

      await tester.pumpWidget(
        wrapApp(
          FormioForm(
            schema: wizardSchema,
            onSubmit: (data) => submitted = data,
          ),
          locale: const Locale('en'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Step 1 of 2'), findsOneWidget);
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.text('Organization is required.'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Najd Tech');
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      expect(find.text('Step 2 of 2'), findsOneWidget);
      await tester.tap(find.text('Submit'));
      await tester.pumpAndSettle();

      expect(submitted?['orgName'], equals('Najd Tech'));
      expect(submitted?['city'], equals('Riyadh'));
    });

    testWidgets('supports custom widget override via FormioComponentRegistry', (
      tester,
    ) async {
      final schema = FormioSchema.fromJson(const <String, Object?>{
        'display': 'form',
        'components': <Map<String, Object?>>[
          <String, Object?>{
            'type': 'textfield',
            'key': 'badgeCode',
            'label': 'Badge',
            'defaultValue': 'VIP-1',
          },
        ],
      });

      final registry = FormioComponentRegistry.defaults.withKeyBuilder(
        'badgeCode',
        (ctx) => Text('CUSTOM:${ctx.fieldState.value}'),
      );

      await tester.pumpWidget(
        wrapApp(FormioForm(schema: schema, registry: registry)),
      );
      await tester.pumpAndSettle();

      expect(find.text('CUSTOM:VIP-1'), findsOneWidget);
    });

    testWidgets(
      'FormioSubmissionViewer renders zero-schema fallback and upgrades with schema',
      (tester) async {
        const payload = <String, Object?>{
          'vendorName': 'Al-Madar Systems',
          'invoiceTotal': '2500.50',
        };

        await tester.pumpWidget(
          wrapApp(
            const FormioSubmissionViewer(data: payload),
            locale: const Locale('en'),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Vendor Name'), findsOneWidget);
        expect(find.text('Al-Madar Systems'), findsOneWidget);

        final schema = FormioSchema.fromJson(const <String, Object?>{
          'components': <Map<String, Object?>>[
            <String, Object?>{
              'type': 'textfield',
              'key': 'vendorName',
              'label': 'Official Supplier',
            },
            <String, Object?>{
              'type': 'currency',
              'key': 'invoiceTotal',
              'label': 'Approved Total',
              'currency': 'SAR',
            },
          ],
        });

        await tester.pumpWidget(
          wrapApp(
            FormioSubmissionViewer(data: payload, schema: schema),
            locale: const Locale('en'),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Official Supplier'), findsOneWidget);
        expect(find.text('2,500.50 SAR'), findsOneWidget);
      },
    );
  });
}
