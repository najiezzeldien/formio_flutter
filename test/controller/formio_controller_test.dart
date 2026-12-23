import 'package:flutter_test/flutter_test.dart';
import 'package:formio_flutter/formio_flutter.dart';

void main() {
  group('FormioController O(1) isolation & lifecycle', () {
    late FormioSchema schema;

    setUp(() {
      schema = FormioSchema.fromJson(const <String, Object?>{
        'display': 'form',
        'components': <Map<String, Object?>>[
          <String, Object?>{
            'type': 'textfield',
            'key': 'firstName',
            'label': 'First Name',
            'validate': <String, Object?>{'required': true},
          },
          <String, Object?>{
            'type': 'textfield',
            'key': 'unrelatedNotes',
            'label': 'Notes',
          },
          <String, Object?>{
            'type': 'select',
            'key': 'entityType',
            'defaultValue': 'individual',
            'values': <Map<String, Object?>>[
              <String, Object?>{'label': 'Individual', 'value': 'individual'},
              <String, Object?>{'label': 'Corporate', 'value': 'corporate'},
            ],
          },
          <String, Object?>{
            'type': 'textfield',
            'key': 'taxNumber',
            'clearOnHide': true,
            'conditional': <String, Object?>{
              'show': true,
              'when': 'entityType',
              'eq': 'corporate',
            },
            'validate': <String, Object?>{'required': true},
          },
          <String, Object?>{
            'type': 'number',
            'key': 'price',
            'defaultValue': 100,
          },
          <String, Object?>{
            'type': 'number',
            'key': 'vat',
            'calculateValue': 'value = data.price * 0.15;',
          },
        ],
      });
    });

    test(
      'notifies ONLY the mutated field and its dependents (O(1) isolation)',
      () {
        final controller = FormioController(schema: schema);
        addTearDown(controller.dispose);

        var firstNameNotifications = 0;
        var unrelatedNotifications = 0;

        controller.fieldListenable('firstName').addListener(() {
          firstNameNotifications++;
        });
        controller.fieldListenable('unrelatedNotes').addListener(() {
          unrelatedNotifications++;
        });

        controller.setValue('firstName', 'Naji');

        expect(firstNameNotifications, equals(1));
        expect(unrelatedNotifications, equals(0));
        expect(controller.getValue('vat').toString(), equals('15'));
      },
    );

    test(
      'hides conditional fields and omits clearOnHide values from submission',
      () {
        final controller = FormioController(
          schema: schema,
          initialData: const <String, Object?>{
            'firstName': 'Naji',
            'entityType': 'corporate',
            'taxNumber': '300000000000003',
          },
        );
        addTearDown(controller.dispose);

        expect(controller.stateOf('taxNumber').isVisible, isTrue);
        expect(
          controller.toSubmissionMap()['taxNumber'],
          equals('300000000000003'),
        );

        controller.setValue('entityType', 'individual');
        expect(controller.stateOf('taxNumber').isVisible, isFalse);
        expect(controller.toSubmissionMap().containsKey('taxNumber'), isFalse);
        expect(controller.validateAll().isValid, isTrue);
      },
    );
  });
}
