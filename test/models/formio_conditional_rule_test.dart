import 'package:flutter_test/flutter_test.dart';
import 'package:formio_flutter/formio_flutter.dart';

void main() {
  group('FormioConditionalRule', () {
    test('legacy when/eq matches scalars, multi-selects, and selectboxes', () {
      final rule = FormioConditionalRule.fromJson(const <String, Object?>{
        'show': true,
        'when': 'channels',
        'eq': 'sms',
      });

      expect(
        rule.isVisible(const <String, Object?>{'channels': 'sms'}),
        isTrue,
      );
      expect(
        rule.isVisible(const <String, Object?>{
          'channels': <Object?>['email', 'sms'],
        }),
        isTrue,
      );
      expect(
        rule.isVisible(const <String, Object?>{
          'channels': <String, Object?>{'sms': true, 'email': false},
        }),
        isTrue,
      );
      expect(
        rule.isVisible(const <String, Object?>{
          'channels': <String, Object?>{'sms': false, 'email': true},
        }),
        isFalse,
      );
      expect(rule.isVisible(const <String, Object?>{}), isFalse);
    });

    test('legacy boolean and numeric eq values compare by meaning', () {
      final boolRule = FormioConditionalRule.fromJson(const <String, Object?>{
        'show': 'false',
        'when': 'agree',
        'eq': 'false',
      });
      expect(
        boolRule.isVisible(const <String, Object?>{'agree': false}),
        isFalse,
      );
      expect(
        boolRule.isVisible(const <String, Object?>{'agree': true}),
        isTrue,
      );

      final numRule = FormioConditionalRule.fromJson(const <String, Object?>{
        'show': true,
        'when': 'qty',
        'eq': '5',
      });
      expect(numRule.isVisible(const <String, Object?>{'qty': 5.0}), isTrue);
    });

    test('Form.io v5 conjunction + conditions with operators', () {
      final rule = FormioConditionalRule.fromJson(const <String, Object?>{
        'show': true,
        'conjunction': 'all',
        'conditions': <Object?>[
          <String, Object?>{
            'component': 'amount',
            'operator': 'greaterThan',
            'value': 1000,
          },
          <String, Object?>{'component': 'notes', 'operator': 'isNotEmpty'},
        ],
      });
      expect(rule.hasCondition, isTrue);
      expect(
        rule.isVisible(const <String, Object?>{
          'amount': '1500.50',
          'notes': 'urgent',
        }),
        isTrue,
      );
      expect(
        rule.isVisible(const <String, Object?>{'amount': '999', 'notes': 'x'}),
        isFalse,
      );

      final anyRule = FormioConditionalRule.fromJson(const <String, Object?>{
        'show': false,
        'conjunction': 'any',
        'conditions': <Object?>[
          <String, Object?>{
            'component': 'type',
            'operator': 'isEqual',
            'value': 'corporate',
          },
          <String, Object?>{
            'component': 'country',
            'operator': 'isEqual',
            'value': 'LY',
          },
        ],
      });
      expect(
        anyRule.isVisible(const <String, Object?>{'country': 'LY'}),
        isFalse,
      );
      expect(
        anyRule.isVisible(const <String, Object?>{'country': 'SA'}),
        isTrue,
      );
    });

    test('empty conditional blocks and blank scripts never hide fields', () {
      final empty = FormioConditionalRule.fromJson(const <String, Object?>{
        'show': null,
        'when': null,
        'eq': '',
        'json': '',
      }, customConditionalJson: '');
      expect(empty.hasCondition, isFalse);
      expect(empty.isVisible(const <String, Object?>{}), isTrue);
    });

    test('controller hides v5 conditional fields reactively', () {
      final controller = FormioController(
        schema: FormioSchema.fromJson(const <String, Object?>{
          'components': <Map<String, Object?>>[
            <String, Object?>{'type': 'number', 'key': 'amount'},
            <String, Object?>{
              'type': 'textarea',
              'key': 'justification',
              'clearOnHide': true,
              'conditional': <String, Object?>{
                'show': true,
                'conjunction': 'all',
                'conditions': <Object?>[
                  <String, Object?>{
                    'component': 'amount',
                    'operator': 'greaterThanOrEqual',
                    'value': 5000,
                  },
                ],
              },
            },
          ],
        }),
      );
      addTearDown(controller.dispose);

      expect(
        controller.fieldListenable('justification').value.isVisible,
        isFalse,
      );
      controller.setValue('amount', 7500);
      expect(
        controller.fieldListenable('justification').value.isVisible,
        isTrue,
      );
      controller.setValue('amount', 10);
      expect(
        controller.fieldListenable('justification').value.isVisible,
        isFalse,
      );
    });
  });
}
