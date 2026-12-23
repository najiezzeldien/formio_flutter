import 'package:formio_flutter/formio_flutter.dart';

/// Sample Form.io schemas, bilingual translation dictionary, and sample
/// submission payloads powering the `formio_flutter` interactive studio.
abstract final class DemoSchemas {
  /// Arabic schema phrase dictionary applied via [FormioSchema.localize] when
  /// the user switches the studio into `ar` (RTL).
  static const Map<String, String> arabicSchemaDictionary = <String, String>{
    'Enterprise Purchase & ZATCA Request': 'طلب مشتريات وفوترة ضريبية (ZATCA)',
    'Requester & Entity Details': 'بيانات مقدم الطلب والجهة',
    'Full Name': 'الاسم الكامل',
    'Enter full name': 'أدخل الاسم الكامل',
    'Work Email': 'البريد الإلكتروني الرسمي',
    'Department (Remote Adapter)': 'الإدارة (محمّلة عبر المحول الشبكي)',
    'Account Type': 'نوع الحساب',
    'Individual': 'فردي',
    'Corporate Entity': 'منشأة تجارية',
    'Commercial Registration (CR)': 'رقم السجل التجاري (10 أرقام)',
    'Appears dynamically via JSONLogic when Corporate is selected.':
        'يظهر تلقائياً عبر JSONLogic عند اختيار منشأة تجارية.',
    'Financial Calculation (Exact FormioDecimal)':
        'الحسابات المالية الدقيقة (FormioDecimal)',
    'Unit Price (SAR)': 'سعر الوحدة (ريال سعودي)',
    'Quantity': 'الكمية',
    'Subtotal (SAR)': 'الإجمالي قبل الضريبة (SAR)',
    'VAT 15% (SAR)': 'ضريبة القيمة المضافة 15% (SAR)',
    'Grand Total (SAR)': 'الإجمالي شامل الضريبة (SAR)',
    'Delivery Schedule (UTC -> Asia/Riyadh)':
        'موعد التسليم (يُحفظ UTC ويُعرض بتوقيت الرياض)',
    'Line Items (DataGrid)': 'بنود الطلب التفصيلية (DataGrid)',
    'Item Description': 'وصف البند',
    'Notes': 'ملاحظات إضافية',
    'Supporting Quotation': 'عرض السعر المرفق',
    'Authorized Signature': 'توقيع صاحب الصلاحية',
    'Urgent Priority Approval': 'اعتماد أولوية عاجلة',
    'Submit Request': 'إرسال واعتماد الطلب',
    'Employee Onboarding Wizard': 'معالج مباشرة موظف جديد',
    'Identity & Contact': 'الهوية والتواصل',
    'Role & Compensation': 'المسمى الوظيفي والبدلات',
    'Review & Readiness': 'تقييم الجاهزية والتوقيع',
    'Phone Number': 'رقم الجوال',
    'Job Title': 'المسمى الوظيفي',
    'Monthly Base Salary (SAR)': 'الراتب الأساسي الشهري (SAR)',
    'Libyan Branch Wallet Limit (LYD - 3 Decimals)':
        'سقف محفظة فرع ليبيا (دينار ليبي - 3 خانات عشرية)',
    'Workspace Readiness Survey': 'استبيان جاهزية بيئة العمل',
    'Laptop & Security Token Issued': 'استلام الحاسب ومفتاح الأمان',
    'VPN & Cloud Access Verified': 'تفعيل الشبكة الآمنة والصلاحيات',
    'Ready': 'جاهز',
    'Pending': 'قيد الإجراء',
    'Employee Signature': 'توقيع الموظف',
    'Service Feedback': 'تقييم جودة الخدمة',
    'Ticket Subject': 'عنوان التذكرة',
    'Priority Level': 'مستوى الأولوية',
    'Standard': 'عادي',
    'High': 'مرتفع',
    'Critical': 'حرج',
    'Overall Satisfaction (1-5 Stars)': 'الرضا العام (من 1 إلى 5 نجوم)',
    'Send Feedback': 'إرسال التقييم',
    'Engineering & Architecture': 'الهندسة والمعمارية البرمجية',
    'Finance & ZATCA Compliance': 'الإدارة المالية والامتثال الضريبي',
    'Cloud Infrastructure & Security': 'البنية السحابية والأمن السيبراني',
    'Product Design & UX': 'تصميم المنتجات وتجربة المستخدم',
  };

  static final Map<String, FormioSchema> _enterpriseCache =
      <String, FormioSchema>{};

  static const Map<String, String> _departmentNames = <String, String>{
    'eng': 'Engineering & Architecture',
    'fin': 'Finance & ZATCA Compliance',
    'sec': 'Cloud Infrastructure & Security',
    'ux': 'Product Design & UX',
  };

  /// Department catalog served by the demo remote adapter and reused by the
  /// submission viewer to resolve stored ids into localized labels.
  static List<FormioSelectOption> departmentOptions(String languageCode) {
    return _departmentNames.entries
        .map(
          (entry) => FormioSelectOption(
            value: entry.key,
            label: languageCode == 'ar'
                ? (arabicSchemaDictionary[entry.value] ?? entry.value)
                : entry.value,
          ),
        )
        .toList(growable: false);
  }

  static final Map<String, FormioSchema> _wizardCache =
      <String, FormioSchema>{};
  static final Map<String, FormioSchema> _customRegistryCache =
      <String, FormioSchema>{};

  /// Returns the flagship Enterprise Form.io schema localized for [languageCode].
  static FormioSchema enterpriseSchema(String languageCode) {
    return _enterpriseCache.putIfAbsent(
      languageCode,
      () => _buildEnterpriseSchema(languageCode),
    );
  }

  static FormioSchema _buildEnterpriseSchema(String languageCode) {
    final base = FormioSchema.fromJson(const <String, Object?>{
      'title': 'Enterprise Purchase & ZATCA Request',
      'display': 'form',
      'components': <Map<String, Object?>>[
        <String, Object?>{
          'type': 'panel',
          'key': 'requesterPanel',
          'label': 'Requester & Entity Details',
          'components': <Map<String, Object?>>[
            <String, Object?>{
              'type': 'columns',
              'key': 'topCols',
              'columns': <Map<String, Object?>>[
                <String, Object?>{
                  'width': 6,
                  'components': <Map<String, Object?>>[
                    <String, Object?>{
                      'type': 'textfield',
                      'key': 'fullName',
                      'label': 'Full Name',
                      'placeholder': 'Enter full name',
                      'validate': <String, Object?>{
                        'required': true,
                        'minLength': 3,
                      },
                    },
                  ],
                },
                <String, Object?>{
                  'width': 6,
                  'components': <Map<String, Object?>>[
                    <String, Object?>{
                      'type': 'email',
                      'key': 'workEmail',
                      'label': 'Work Email',
                      'placeholder': 'name@company.sa',
                      'validate': <String, Object?>{'required': true},
                    },
                  ],
                },
              ],
            },
            <String, Object?>{
              'type': 'select',
              'key': 'department',
              'label': 'Department (Remote Adapter)',
              'dataSrc': 'url',
              'data': <String, Object?>{
                'url': 'https://api.example/departments',
              },
              'valueProperty': 'id',
              'template': '<span>{{ item.name }}</span>',
              'validate': <String, Object?>{'required': true},
            },
            <String, Object?>{
              'type': 'radio',
              'key': 'accountType',
              'label': 'Account Type',
              'defaultValue': 'corporate',
              'values': <Map<String, Object?>>[
                <String, Object?>{'label': 'Individual', 'value': 'individual'},
                <String, Object?>{
                  'label': 'Corporate Entity',
                  'value': 'corporate',
                },
              ],
            },
            <String, Object?>{
              'type': 'textfield',
              'key': 'commercialRegistration',
              'label': 'Commercial Registration (CR)',
              'placeholder': '1010000000',
              'description': 'Appears dynamically via JSONLogic when Corporate is selected.',
              'conditional': <String, Object?>{
                'json': <String, Object?>{
                  '==': <Object?>[
                    <String, Object?>{'var': 'data.accountType'},
                    'corporate',
                  ],
                },
              },
              'validate': <String, Object?>{
                'required': true,
                'pattern': r'^\d{10}$',
              },
            },
          ],
        },
        <String, Object?>{
          'type': 'panel',
          'key': 'financePanel',
          'label': 'Financial Calculation (Exact FormioDecimal)',
          'components': <Map<String, Object?>>[
            <String, Object?>{
              'type': 'columns',
              'key': 'priceCols',
              'columns': <Map<String, Object?>>[
                <String, Object?>{
                  'width': 6,
                  'components': <Map<String, Object?>>[
                    <String, Object?>{
                      'type': 'currency',
                      'key': 'unitPrice',
                      'label': 'Unit Price (SAR)',
                      'currency': 'SAR',
                      'defaultValue': '1250.50',
                      'validate': <String, Object?>{'required': true, 'min': 1},
                    },
                  ],
                },
                <String, Object?>{
                  'width': 6,
                  'components': <Map<String, Object?>>[
                    <String, Object?>{
                      'type': 'number',
                      'key': 'quantity',
                      'label': 'Quantity',
                      'decimalLimit': 0,
                      'defaultValue': 3,
                      'validate': <String, Object?>{
                        'required': true,
                        'min': 1,
                        'max': 500,
                      },
                    },
                  ],
                },
              ],
            },
            <String, Object?>{
              'type': 'columns',
              'key': 'totalsCols',
              'columns': <Map<String, Object?>>[
                <String, Object?>{
                  'width': 4,
                  'components': <Map<String, Object?>>[
                    <String, Object?>{
                      'type': 'currency',
                      'key': 'subtotal',
                      'label': 'Subtotal (SAR)',
                      'currency': 'SAR',
                      'disabled': true,
                      'calculateValue':
                          'value = data.unitPrice * data.quantity;',
                    },
                  ],
                },
                <String, Object?>{
                  'width': 4,
                  'components': <Map<String, Object?>>[
                    <String, Object?>{
                      'type': 'currency',
                      'key': 'vatAmount',
                      'label': 'VAT 15% (SAR)',
                      'currency': 'SAR',
                      'disabled': true,
                      'calculateValue': 'value = data.subtotal * 0.15;',
                    },
                  ],
                },
                <String, Object?>{
                  'width': 4,
                  'components': <Map<String, Object?>>[
                    <String, Object?>{
                      'type': 'currency',
                      'key': 'grandTotal',
                      'label': 'Grand Total (SAR)',
                      'currency': 'SAR',
                      'disabled': true,
                      'calculateValue':
                          'value = data.subtotal + data.vatAmount;',
                    },
                  ],
                },
              ],
            },
            <String, Object?>{
              'type': 'datetime',
              'key': 'deliveryAt',
              'label': 'Delivery Schedule (UTC -> Asia/Riyadh)',
              'enableTime': true,
            },
            <String, Object?>{
              'type': 'switch',
              'key': 'urgentApproval',
              'label': 'Urgent Priority Approval',
              'defaultValue': true,
            },
          ],
        },
        <String, Object?>{
          'type': 'datagrid',
          'key': 'lineItems',
          'label': 'Line Items (DataGrid)',
          'components': <Map<String, Object?>>[
            <String, Object?>{
              'type': 'textfield',
              'key': 'itemName',
              'label': 'Item Description',
              'validate': <String, Object?>{'required': true},
            },
            <String, Object?>{
              'type': 'textfield',
              'key': 'notes',
              'label': 'Notes',
            },
          ],
        },
        <String, Object?>{
          'type': 'file',
          'key': 'attachments',
          'label': 'Supporting Quotation',
          'multiple': true,
        },
        <String, Object?>{
          'type': 'signature',
          'key': 'authorizedSignature',
          'label': 'Authorized Signature',
          'validate': <String, Object?>{'required': true},
        },
        <String, Object?>{
          'type': 'button',
          'key': 'submit',
          'action': 'submit',
          'label': 'Submit Request',
        },
      ],
    });
    return languageCode == 'ar' ? base.localize(arabicSchemaDictionary) : base;
  }

  /// Returns a 3-step Wizard schema localized for [languageCode].
  static FormioSchema wizardSchema(String languageCode) {
    return _wizardCache.putIfAbsent(
      languageCode,
      () => _buildWizardSchema(languageCode),
    );
  }

  static FormioSchema _buildWizardSchema(String languageCode) {
    final base = FormioSchema.fromJson(const <String, Object?>{
      'title': 'Employee Onboarding Wizard',
      'display': 'wizard',
      'components': <Map<String, Object?>>[
        <String, Object?>{
          'type': 'panel',
          'key': 'stepIdentity',
          'title': 'Identity & Contact',
          'components': <Map<String, Object?>>[
            <String, Object?>{
              'type': 'textfield',
              'key': 'employeeName',
              'label': 'Full Name',
              'validate': <String, Object?>{'required': true, 'minLength': 3},
            },
            <String, Object?>{
              'type': 'email',
              'key': 'employeeEmail',
              'label': 'Work Email',
              'validate': <String, Object?>{'required': true},
            },
            <String, Object?>{
              'type': 'phoneNumber',
              'key': 'phone',
              'label': 'Phone Number',
              'prefix': '+966',
              'placeholder': '500000000',
              'validate': <String, Object?>{'required': true},
            },
          ],
        },
        <String, Object?>{
          'type': 'panel',
          'key': 'stepRole',
          'title': 'Role & Compensation',
          'components': <Map<String, Object?>>[
            <String, Object?>{
              'type': 'textfield',
              'key': 'jobTitle',
              'label': 'Job Title',
              'defaultValue': 'Principal Flutter Engineer',
              'validate': <String, Object?>{'required': true},
            },
            <String, Object?>{
              'type': 'currency',
              'key': 'baseSalarySar',
              'label': 'Monthly Base Salary (SAR)',
              'currency': 'SAR',
              'defaultValue': '28500.00',
              'validate': <String, Object?>{'required': true, 'min': 3000},
            },
            <String, Object?>{
              'type': 'currency',
              'key': 'branchLimitLyd',
              'label': 'Libyan Branch Wallet Limit (LYD - 3 Decimals)',
              'currency': 'LYD',
              'defaultValue': '1500.759',
            },
          ],
        },
        <String, Object?>{
          'type': 'panel',
          'key': 'stepReadiness',
          'title': 'Review & Readiness',
          'components': <Map<String, Object?>>[
            <String, Object?>{
              'type': 'survey',
              'key': 'readinessSurvey',
              'label': 'Workspace Readiness Survey',
              'questions': <Map<String, Object?>>[
                <String, Object?>{
                  'label': 'Laptop & Security Token Issued',
                  'value': 'hardware',
                },
                <String, Object?>{
                  'label': 'VPN & Cloud Access Verified',
                  'value': 'access',
                },
              ],
              'values': <Map<String, Object?>>[
                <String, Object?>{'label': 'Ready', 'value': 'ready'},
                <String, Object?>{'label': 'Pending', 'value': 'pending'},
              ],
              'validate': <String, Object?>{'required': true},
            },
            <String, Object?>{
              'type': 'signature',
              'key': 'employeeSignature',
              'label': 'Employee Signature',
              'validate': <String, Object?>{'required': true},
            },
          ],
        },
      ],
    });
    return languageCode == 'ar' ? base.localize(arabicSchemaDictionary) : base;
  }

  /// Returns a schema demonstrating `FormioComponentRegistry` UI overrides.
  static FormioSchema customRegistrySchema(String languageCode) {
    return _customRegistryCache.putIfAbsent(
      languageCode,
      () => _buildCustomRegistrySchema(languageCode),
    );
  }

  static FormioSchema _buildCustomRegistrySchema(String languageCode) {
    final base = FormioSchema.fromJson(const <String, Object?>{
      'title': 'Service Feedback',
      'display': 'form',
      'components': <Map<String, Object?>>[
        <String, Object?>{
          'type': 'panel',
          'key': 'feedbackPanel',
          'label': 'Service Feedback',
          'components': <Map<String, Object?>>[
            <String, Object?>{
              'type': 'textfield',
              'key': 'ticketSubject',
              'label': 'Ticket Subject',
              'validate': <String, Object?>{'required': true},
            },
            <String, Object?>{
              'type': 'radio',
              'key': 'priorityLevel',
              'label': 'Priority Level',
              'defaultValue': 'high',
              'values': <Map<String, Object?>>[
                <String, Object?>{'label': 'Standard', 'value': 'standard'},
                <String, Object?>{'label': 'High', 'value': 'high'},
                <String, Object?>{'label': 'Critical', 'value': 'critical'},
              ],
            },
            <String, Object?>{
              'type': 'number',
              'key': 'satisfactionRating',
              'label': 'Overall Satisfaction (1-5 Stars)',
              'defaultValue': 5,
              'validate': <String, Object?>{
                'required': true,
                'min': 1,
                'max': 5,
              },
            },
            <String, Object?>{
              'type': 'button',
              'key': 'submit',
              'action': 'submit',
              'label': 'Send Feedback',
            },
          ],
        },
      ],
    });
    return languageCode == 'ar' ? base.localize(arabicSchemaDictionary) : base;
  }

  /// Sample validated submission payload rendered in `FormioSubmissionViewer`.
  static const Map<String, Object?> sampleSubmissionData = <String, Object?>{
    'fullName': 'Naji Ezzeldien',
    'workEmail': 'procurement@example.com',
    'department': 'eng',
    'accountType': 'corporate',
    'commercialRegistration': '1010654321',
    'unitPrice': '1250.50',
    'quantity': 3,
    'subtotal': '3751.50',
    'vatAmount': '562.73',
    'grandTotal': '4314.23',
    'deliveryAt': '2026-12-24T09:30:00.000Z',
    'urgentApproval': true,
    'lineItems': <Map<String, Object?>>[
      <String, Object?>{
        'itemName': 'Enterprise Cloud Cluster License',
        'notes': 'Annual production tier',
      },
      <String, Object?>{
        'itemName': 'Hardware Security Modules (HSM)',
        'notes': 'ZATCA Phase-2 ECDSA signing',
      },
    ],
    'submit': true,
  };
}
