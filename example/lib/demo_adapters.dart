import 'package:formio_flutter/formio_flutter.dart';

import 'demo_schemas.dart';

/// Sample implementation of [FormioNetworkAdapter] and [FormioFileAdapter]
/// demonstrating how host apps plug in their own HTTP client and file picker.
class DemoEnvironmentAdapters
    implements FormioNetworkAdapter, FormioFileAdapter {
  /// Creates an adapter that resolves the active language lazily through
  /// [resolveLanguageCode] and reports file taps through [onPreviewFile].
  const DemoEnvironmentAdapters({
    required this.resolveLanguageCode,
    required this.onPreviewFile,
  });

  /// Returns the active ISO 639-1 language code (`ar` or `en`) at fetch time so
  /// remote labels follow in-app language switches.
  final String Function() resolveLanguageCode;

  /// Callback invoked when the user taps an attached file row.
  final void Function(FormioFileData file) onPreviewFile;

  @override
  Future<Object?> fetchJson({
    required String url,
    required FormioComponentSchema component,
    Map<String, String> headers = const <String, String>{},
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 220));
    return DemoSchemas.departmentOptions(resolveLanguageCode())
        .map(
          (option) => <String, Object?>{
            'id': option.value,
            'name': option.label,
          },
        )
        .toList(growable: false);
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
