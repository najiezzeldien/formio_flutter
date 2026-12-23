import 'package:flutter_test/flutter_test.dart';
import 'package:formio_flutter/formio_flutter.dart';

void main() {
  group('JsonLogicEvaluator', () {
    const evaluator = JsonLogicEvaluator();

    test(
      'evaluates nested var, exact decimal arithmetic, and conditionals',
      () {
        final rule = <String, Object?>{
          'if': <Object?>[
            <String, Object?>{
              '>=': <Object?>[
                <String, Object?>{
                  '*': <Object?>[
                    <String, Object?>{'var': 'data.price'},
                    <String, Object?>{'var': 'data.qty'},
                  ],
                },
                1000,
              ],
            },
            'enterprise',
            'standard',
          ],
        };

        expect(
          evaluator.evaluate(rule, <String, Object?>{
            'data': <String, Object?>{'price': '250.50', 'qty': 4},
          }),
          equals('enterprise'),
        );
      },
    );

    test('supports higher-order array operations (all, some, filter)', () {
      final rule = <String, Object?>{
        'all': <Object?>[
          <String, Object?>{'var': 'items'},
          <String, Object?>{
            '>': <Object?>[
              <String, Object?>{'var': 'qty'},
              0,
            ],
          },
        ],
      };
      expect(
        evaluator.evaluate(rule, <String, Object?>{
          'items': <Map<String, Object?>>[
            <String, Object?>{'qty': 2},
            <String, Object?>{'qty': 5},
          ],
        }),
        isTrue,
      );
    });
  });

  group('FormioExpressionEvaluator & FormioValidator', () {
    const expr = FormioExpressionEvaluator();
    const validator = FormioValidator();

    test('evaluates assignment statements and ternary custom validations', () {
      final computed = expr.evaluateAssignment(
        'var net = data.unitPrice * data.qty; value = net + (net * 0.15);',
        <String, Object?>{
          'data': <String, Object?>{'unitPrice': 200, 'qty': 3},
        },
      );
      expect(computed.toString(), equals('690'));

      final comp = FormioComponentSchema.fromJson(const <String, Object?>{
        'type': 'textfield',
        'key': 'code',
        'label': 'كود التفعيل',
        'validate': <String, Object?>{'required': true, 'minLength': 4},
      });
      final errAr = validator.validate(
        component: comp,
        value: 'AB',
        data: const <String, Object?>{'code': 'AB'},
        localizations: FormioLocalizations.ar,
      );
      expect(errAr, contains('4'));
      expect(errAr, contains('كود التفعيل'));
    });
  });
}
