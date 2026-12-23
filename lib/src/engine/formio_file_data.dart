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
    return FormioFileData(
      name: (json['originalName'] ?? json['name'] ?? 'attachment').toString(),
      sizeBytes: size,
      mimeType: (json['type'] ?? 'application/octet-stream').toString(),
      url: json['url']?.toString(),
      storage: (json['storage'] ?? 'url').toString(),
    );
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
