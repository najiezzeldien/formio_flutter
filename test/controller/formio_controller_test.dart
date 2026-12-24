import 'package:flutter_test/flutter_test.dart';
import 'package:formio_kit/formio_kit.dart';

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

    test('isolates duplicate layout container keys and preserves visible sibling clearOnHide data', () {
      final duplicateSchema = FormioSchema.fromJson(const <String, Object?>{
        'display': 'form',
        'components': <Map<String, Object?>>[
          <String, Object?>{
            'type': 'select',
            'key': 'branch',
            'defaultValue': 'a',
            'values': <Map<String, Object?>>[
              <String, Object?>{'label': 'Branch A', 'value': 'a'},
              <String, Object?>{'label': 'Branch B', 'value': 'b'},
            ],
          },
          <String, Object?>{
            'type': 'panel',
            'key': 'panel',
            'label': 'Always Visible Header Panel',
            'components': <Map<String, Object?>>[
              <String, Object?>{
                'type': 'columns',
                'key': 'columns',
                'columns': <Map<String, Object?>>[
                  <String, Object?>{
                    'width': 6,
                    'components': <Map<String, Object?>>[
                      <String, Object?>{
                        'type': 'datetime',
                        'key': 'enrollmentdate',
                        'disabled': true,
                      },
                    ],
                  },
                  <String, Object?>{
                    'width': 6,
                    'components': <Map<String, Object?>>[
                      <String, Object?>{
                        'type': 'textfield',
                        'key': 'employeeCode',
                        'validate': <String, Object?>{'required': true},
                      },
                    ],
                  },
                ],
              },
            ],
          },
          <String, Object?>{
            'type': 'panel',
            'key': 'panel',
            'label': 'Conditionally Hidden Sibling Panel Sharing Key',
            'conditional': <String, Object?>{
              'show': true,
              'when': 'branch',
              'eq': 'b',
            },
            'components': <Map<String, Object?>>[
              <String, Object?>{
                'type': 'columns',
                'key': 'columns',
                'columns': <Map<String, Object?>>[
                  <String, Object?>{
                    'width': 12,
                    'components': <Map<String, Object?>>[
                      <String, Object?>{
                        'type': 'datetime',
                        'key': 'enrollmentdate',
                        'clearOnHide': true,
                      },
                      <String, Object?>{
                        'type': 'textfield',
                        'key': 'branchBRequired',
                        'validate': <String, Object?>{'required': true},
                      },
                    ],
                  },
                ],
              },
            ],
          },
        ],
      });

      final controller = FormioController(
        schema: duplicateSchema,
        initialData: const <String, Object?>{
          'enrollmentdate': '2017-12-30',
          'employeeCode': 'EMP-001',
        },
      );
      addTearDown(controller.dispose);

      final firstPanel = duplicateSchema.components[1];
      final secondPanel = duplicateSchema.components[2];
      final firstEnrollment =
          firstPanel.components.first.columns.first.components.first;
      final secondEnrollment =
          secondPanel.components.first.columns.first.components.first;

      expect(controller.nodeStateOf(firstPanel).isVisible, isTrue);
      expect(controller.nodeStateOf(secondPanel).isVisible, isFalse);
      expect(controller.nodeStateOf(firstEnrollment).isVisible, isTrue);
      expect(controller.nodeStateOf(firstEnrollment).isDisabled, isTrue);
      expect(controller.nodeStateOf(secondEnrollment).isVisible, isFalse);
      expect(controller.nodeStateOf(secondEnrollment).isDisabled, isFalse);

      // Even though secondEnrollment is hidden with clearOnHide: true,
      // firstEnrollment is visible so enrollmentdate MUST remain in output.
      final submission = controller.toSubmissionMap();
      expect(submission['enrollmentdate'], equals('2017-12-30'));
      expect(submission['employeeCode'], equals('EMP-001'));
      expect(controller.validateAll().isValid, isTrue);
    });

    test('deduplicates identical remote select fetches while isolating distinct URLs on duplicate keys', () async {
      final requestedUrls = <String>[];
      final adapter = _RecordingNetworkAdapter((url) async {
        requestedUrls.add(url);
        if (url.contains('employees')) {
          return <Map<String, Object?>>[
            <String, Object?>{'value': '1', 'label': 'Ayman'},
          ];
        }
        return <Map<String, Object?>>[
          <String, Object?>{'value': '9', 'label': 'Director'},
        ];
      });

      final remoteSchema = FormioSchema.fromJson(const <String, Object?>{
        'components': <Map<String, Object?>>[
          <String, Object?>{
            'type': 'select',
            'key': 'empId',
            'dataSrc': 'url',
            'data': <String, Object?>{'url': 'https://api.test/employees'},
          },
          <String, Object?>{
            'type': 'select',
            'key': 'empId',
            'dataSrc': 'url',
            'data': <String, Object?>{'url': 'https://api.test/employees'},
          },
          <String, Object?>{
            'type': 'select',
            'key': 'approverId',
            'dataSrc': 'url',
            'data': <String, Object?>{'url': 'https://api.test/employees'},
          },
          <String, Object?>{
            'type': 'select',
            'key': 'approverId',
            'dataSrc': 'url',
            'data': <String, Object?>{'url': 'https://api.test/directors'},
          },
        ],
      });

      final controller = FormioController(
        schema: remoteSchema,
        networkAdapter: adapter,
      );
      addTearDown(controller.dispose);

      await Future<void>.delayed(Duration.zero);

      // Identical URL+config across 3 nodes fetched ONCE; distinct directors URL fetched ONCE.
      expect(
        requestedUrls,
        equals(<String>[
          'https://api.test/employees',
          'https://api.test/directors',
        ]),
      );
      expect(
        controller
            .nodeStateOf(remoteSchema.components[0])
            .remoteOptions
            ?.single
            .label,
        equals('Ayman'),
      );
      expect(
        controller
            .nodeStateOf(remoteSchema.components[1])
            .remoteOptions
            ?.single
            .label,
        equals('Ayman'),
      );
      expect(
        controller
            .nodeStateOf(remoteSchema.components[2])
            .remoteOptions
            ?.single
            .label,
        equals('Ayman'),
      );
      expect(
        controller
            .nodeStateOf(remoteSchema.components[3])
            .remoteOptions
            ?.single
            .label,
        equals('Director'),
      );
    });
  });
}

final class _RecordingNetworkAdapter implements FormioNetworkAdapter {
  const _RecordingNetworkAdapter(this._handler);

  final Future<Object?> Function(String url) _handler;

  @override
  Future<Object?> fetchJson({
    required String url,
    required FormioComponentSchema component,
    Map<String, String> headers = const <String, String>{},
  }) => _handler(url);
}
