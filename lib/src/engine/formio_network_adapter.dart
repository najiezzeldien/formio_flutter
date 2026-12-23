import '../models/formio_component_schema.dart';

/// Host-supplied HTTP adapter resolving remote Form.io select options
/// (`dataSrc: 'url'`) using the host app's existing networking stack, auth
/// tokens, and tenant interceptors.
abstract interface class FormioNetworkAdapter {
  /// Fetches a decoded JSON payload (`List<Object?>` or `Map<String, Object?>`)
  /// from [url] for [component].
  Future<Object?> fetchJson({
    required String url,
    required FormioComponentSchema component,
    Map<String, String> headers = const <String, String>{},
  });
}
