import 'package:formio_flutter/formio_flutter.dart';

import 'demo_schemas.dart';

/// Sample implementation of [FormioNetworkAdapter] and [FormioFileAdapter]
/// demonstrating how host apps plug in their own HTTP client and file picker.
class DemoEnvironmentAdapters
    implements FormioNetworkAdapter, FormioFileAdapter {
  /// Creates an adapter instance aware of the active [languageCode] and file
  /// preview callback [onPreviewFile].
  const DemoEnvironmentAdapters({
    required this.languageCode,
    required this.onPreviewFile,
  });

  /// Active ISO 639-1 language code (`ar` or `en`).
  final String languageCode;

  /// Callback invoked when the user taps an attached file row.
  final void Function(FormioFileData file) onPreviewFile;

  @override
  Future<Object?> fetchJson({
    required String url,
    required FormioComponentSchema component,
    Map<String, String> headers = const <String, String>{},
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 220));
    String tr(String en) => languageCode == 'ar'
        ? (DemoSchemas.arabicSchemaDictionary[en] ?? en)
        : en;

    return <Map<String, Object?>>[
      <String, Object?>{
        'id': 'eng',
        'name': tr('Engineering & Architecture'),
      },
      <String, Object?>{
        'id': 'fin',
        'name': tr('Finance & ZATCA Compliance'),
      },
      <String, Object?>{
        'id': 'sec',
        'name': tr('Cloud Infrastructure & Security'),
      },
      <String, Object?>{
        'id': 'ux',
        'name': tr('Product Design & UX'),
      },
    ];
  }

  @override
  Future<List<FormioFileData>> pickFiles({
    required FormioComponentSchema component,
    required bool allowMultiple,
  }) async {
    final timestamp = WesternDigitsNormalizer.normalize(
      DateTime.now().millisecondsSinceEpoch.toString().substring(8),
    );
    return <FormioFileData>[
      FormioFileData(
        name: 'Vendor_Quotation_$timestamp.pdf',
        sizeBytes: 248320,
        mimeType: 'application/pdf',
        storage: 'url',
        url: 'https://example.org/files/Vendor_Quotation_$timestamp.pdf',
      ),
    ];
  }

  @override
  Future<void> openFile(FormioFileData file) async {
    onPreviewFile(file);
  }
}
