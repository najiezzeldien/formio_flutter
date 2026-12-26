import 'dart:convert';

import 'package:flutter/foundation.dart';

/// Immutable metadata and optional in-memory payload for a Form.io `file` field.
@immutable
class FormioFileData {
  /// Creates a file attachment record.
  const FormioFileData({
    required this.name,
    required this.sizeBytes,
    this.mimeType = 'application/octet-stream',
    this.url,
    this.storage = 'base64',
    this.bytes,
  });

  /// Parses a [FormioFileData] entry from a Form.io submission file map.
  factory FormioFileData.fromJson(Map<String, Object?> json) {
    final rawSize = json['size'];
    final size = rawSize is num
        ? rawSize.toInt()
        : (int.tryParse(rawSize?.toString() ?? '') ?? 0);
    final rawUrl =
        (json['url'] ??
                json['path'] ??
                json['filePath'] ??
                json['source'] ??
                json['file'])
            ?.toString()
            .trim();
    final url = (rawUrl != null && rawUrl.isNotEmpty && rawUrl != 'null')
        ? rawUrl
        : null;
    final rawName =
        (json['originalName'] ??
                json['name'] ??
                json['fileName'] ??
                json['displayName'])
            ?.toString()
            .trim() ??
        '';
    final effectiveName = cleanFileName(
      rawName.isNotEmpty ? rawName : (url ?? 'attachment'),
    );
    return FormioFileData(
      name: effectiveName,
      sizeBytes: size,
      mimeType: (json['type'] ?? 'application/octet-stream').toString(),
      url: url,
      storage: (json['storage'] ?? 'url').toString(),
    );
  }

  /// Creates a [FormioFileData] descriptor from a direct file URL or relative
  /// server path string.
  factory FormioFileData.fromUrlString(String rawUrl) {
    final trimmed = rawUrl.trim();
    return FormioFileData(
      name: cleanFileName(trimmed),
      sizeBytes: 0,
      url: trimmed,
      storage: trimmed.startsWith('data:') ? 'base64' : 'url',
    );
  }

  /// Parses any Form.io file field payload (`List`, single `Map`, JSON string,
  /// or URL/path string) into normalized [FormioFileData] descriptors.
  static List<FormioFileData> parseValue(Object? raw) {
    if (raw == null) return const <FormioFileData>[];
    if (raw is FormioFileData) return <FormioFileData>[raw];
    if (raw is Map) {
      return <FormioFileData>[
        FormioFileData.fromJson(
          raw.map((k, v) => MapEntry<String, Object?>(k.toString(), v)),
        ),
      ];
    }
    if (raw is String) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty || trimmed.toLowerCase() == 'null') {
        return const <FormioFileData>[];
      }
      if (trimmed.startsWith('[') || trimmed.startsWith('{')) {
        try {
          return parseValue(jsonDecode(trimmed));
        } on FormatException {
          // Fall through to plain URL string handling.
        }
      }
      return <FormioFileData>[FormioFileData.fromUrlString(trimmed)];
    }
    if (raw is List) {
      final out = <FormioFileData>[];
      for (final item in raw) {
        out.addAll(parseValue(item));
      }
      return out;
    }
    return const <FormioFileData>[];
  }

  /// Extracts a human-readable basename from [raw], stripping query/fragment
  /// parameters first and then removing server `$$` timestamp/GUID prefixes
  /// when present on the filename itself.
  static String cleanFileName(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return 'attachment';
    if (text.startsWith('data:')) return 'attachment';
    final withoutQuery = text.split('?').first.split('#').first.trim();
    var basename = withoutQuery.split('/').last.split(r'\').last.trim();
    if (basename.contains(r'$$')) {
      final tail = basename.split(r'$$').last.trim();
      if (tail.isNotEmpty) basename = tail;
    }
    return basename.isNotEmpty ? basename : 'attachment';
  }

  /// Original user-visible filename (including extension).
  final String name;

  /// Byte length of the file payload.
  final int sizeBytes;

  /// MIME media type (such as `application/pdf` or `image/png`).
  final String mimeType;

  /// Remote download or data URI when uploaded or encoded.
  final String? url;

  /// Form.io storage provider identifier (`base64`, `url`, `s3`).
  final String storage;

  /// Optional raw bytes kept in memory prior to remote upload.
  final Uint8List? bytes;

  /// Serializes this file descriptor into a Form.io-compatible JSON map.
  Map<String, Object?> toJson() => <String, Object?>{
    'name': name,
    'originalName': name,
    'size': sizeBytes,
    'type': mimeType,
    'storage': storage,
    if (url != null) 'url': url,
  };
}
