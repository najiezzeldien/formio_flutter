import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../core/western_digits_normalizer.dart';
import '../engine/formio_file_data.dart';
import '../registry/formio_component_build_context.dart';
import '../theme/formio_presentation_styles.dart';
import '../theme/formio_theme_data.dart';
import 'formio_field_chrome.dart';

/// Built-in renderer for Form.io `file` attachment components delegating I/O
/// to `FormioFileAdapter`.
///
/// Supports both `FormioFilePresentation.dropzone` (outlined dropzone card) and
/// `FormioFilePresentation.button` (compact outlined button) across Light and
/// Dark themes.
class FormioFileComponent extends StatelessWidget {
  /// Creates a file attachment Form.io component.
  const FormioFileComponent({
    required this.contextData,
    this.suppressChrome = false,
    super.key,
  });

  /// Component build context supplying schema, state, adapter, and callbacks.
  final FormioComponentBuildContext contextData;

  /// Whether to omit the outer [FormioFieldChrome] label wrapper (used inside
  /// compact `datagrid` table cells).
  final bool suppressChrome;

  static List<FormioFileData> _parseFiles(Object? raw) {
    if (raw == null) return const <FormioFileData>[];
    if (raw is FormioFileData) return <FormioFileData>[raw];
    if (raw is Map) {
      final entry = FormioFileData.fromJson(
        raw.map((k, v) => MapEntry<String, Object?>(k.toString(), v)),
      );
      return (entry.url != null && entry.url!.isNotEmpty)
          ? <FormioFileData>[entry]
          : const <FormioFileData>[];
    }
    if (raw is String) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty ||
          trimmed == 'null' ||
          trimmed == '[]' ||
          trimmed == '{}') {
        return const <FormioFileData>[];
      }
      if (trimmed.startsWith('[') || trimmed.startsWith('{')) {
        try {
          return _parseFiles(jsonDecode(trimmed));
        } on FormatException {
          return const <FormioFileData>[];
        }
      }
      return <FormioFileData>[FormioFileData.fromUrlString(trimmed)];
    }
    if (raw is List) {
      final parsed = <FormioFileData>[];
      for (final item in raw) {
        if (item is FormioFileData) {
          parsed.add(item);
        } else if (item is Map) {
          final entry = FormioFileData.fromJson(
            item.map((k, v) => MapEntry<String, Object?>(k.toString(), v)),
          );
          if (entry.url != null || entry.name != 'attachment') {
            parsed.add(entry);
          }
        } else if (item is String) {
          final sub = _parseFiles(item);
          parsed.addAll(sub);
        }
      }
      return parsed;
    }
    return const <FormioFileData>[];
  }

  Future<void> _pickFiles() async {
    final adapter = contextData.fileAdapter;
    if (adapter == null || contextData.isReadOnly) return;
    final picked = await adapter.pickFiles(
      component: contextData.component,
      allowMultiple: contextData.component.multiple,
    );
    if (picked.isEmpty) return;

    final existing = _parseFiles(contextData.fieldState.value);
    final merged = contextData.component.multiple
        ? <FormioFileData>[...existing, ...picked]
        : <FormioFileData>[picked.first];
    contextData.onChanged(
      merged.map((f) => f.toJson()).toList(growable: false),
    );
  }

  @override
  Widget build(BuildContext context) {
    final comp = contextData.component;
    final theme = contextData.theme;
    final files = _parseFiles(contextData.fieldState.value);
    final canPick = !contextData.isReadOnly && contextData.fileAdapter != null;
    final promptLabel = comp.placeholder.isNotEmpty
        ? comp.placeholder
        : contextData.localizations.attachFileLabel;

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (!contextData.isReadOnly)
          theme.filePresentation == FormioFilePresentation.button
              ? _FormioFileButtonTrigger(
                  theme: theme,
                  label: promptLabel,
                  onTap: canPick ? _pickFiles : null,
                )
              : _FormioFileDropzoneTrigger(
                  theme: theme,
                  label: promptLabel,
                  onTap: canPick ? _pickFiles : null,
                )
        else if (files.isEmpty)
          _FormioReadOnlyEmptyFileBox(theme: theme),
        if (files.isNotEmpty) ...<Widget>[
          if (!contextData.isReadOnly) const SizedBox(height: 8),
          for (var i = 0; i < files.length; i++)
            _FormioAttachedFileTile(
              file: files[i],
              contextData: contextData,
              onOpen: contextData.fileAdapter == null
                  ? null
                  : () => contextData.fileAdapter!.openFile(files[i]),
              onDelete: () {
                final updated = List<FormioFileData>.of(files)..removeAt(i);
                contextData.onChanged(
                  updated.map((f) => f.toJson()).toList(growable: false),
                );
              },
            ),
        ],
      ],
    );

    if (suppressChrome) return body;

    return FormioFieldChrome(
      component: comp,
      errorText: contextData.fieldState.errorText,
      isRequiredOverride: contextData.fieldState.isRequired,
      child: body,
    );
  }
}

class _FormioFileDropzoneTrigger extends StatelessWidget {
  const _FormioFileDropzoneTrigger({
    required this.theme,
    required this.label,
    required this.onTap,
  });

  final FormioThemeData theme;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final accent = theme.resolveDropzoneAccentColor(context);
    final radius = BorderRadius.circular(theme.inputBorderRadius);

    return Opacity(
      opacity: onTap == null ? 0.55 : 1.0,
      child: Material(
        color: theme.resolveDropzoneBackgroundColor(context),
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Container(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: 16,
              vertical: 15,
            ),
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(
                color: theme.resolveDropzoneBorderColor(context),
                width: 1.3,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Icon(Icons.cloud_upload_outlined, size: 20, color: accent),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: theme.effectiveButtonTextStyle(
                      context,
                      foregroundColor: accent,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FormioFileButtonTrigger extends StatelessWidget {
  const _FormioFileButtonTrigger({
    required this.theme,
    required this.label,
    required this.onTap,
  });

  final FormioThemeData theme;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: const Icon(Icons.attach_file_rounded, size: 18),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: theme.resolvePrimaryColor(context),
        side: BorderSide(color: theme.resolveBorderColor(context)),
        textStyle: theme.effectiveButtonTextStyle(context),
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(theme.inputBorderRadius),
        ),
      ),
    );
  }
}

class _FormioAttachedFileTile extends StatelessWidget {
  const _FormioAttachedFileTile({
    required this.file,
    required this.contextData,
    required this.onOpen,
    required this.onDelete,
  });

  final FormioFileData file;
  final FormioComponentBuildContext contextData;
  final VoidCallback? onOpen;
  final VoidCallback onDelete;

  static String _formatBytes(int bytes) {
    if (bytes < 1024) {
      return '${WesternDigitsNormalizer.normalize(bytes.toString())} B';
    }
    if (bytes < 1024 * 1024) {
      final kb = (bytes / 1024).toStringAsFixed(1);
      return '${WesternDigitsNormalizer.normalize(kb)} KB';
    }
    final mb = (bytes / (1024 * 1024)).toStringAsFixed(2);
    return '${WesternDigitsNormalizer.normalize(mb)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final theme = contextData.theme;
    final radius = BorderRadius.circular(theme.inputBorderRadius);

    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: 6),
      child: Material(
        color: theme.resolveSurfaceColor(context),
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onOpen,
          child: Container(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: 12,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(color: theme.resolveBorderColor(context)),
            ),
            child: Row(
              children: <Widget>[
                Icon(
                  Icons.insert_drive_file_outlined,
                  size: 19,
                  color: theme.resolvePrimaryColor(context),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        file.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.effectiveInputTextStyle(
                          context,
                          isReadOnly: false,
                        ),
                      ),
                      if (file.sizeBytes > 0)
                        Text(
                          _formatBytes(file.sizeBytes),
                          textDirection: TextDirection.ltr,
                          style: theme.effectiveDescriptionTextStyle(context),
                        ),
                    ],
                  ),
                ),
                if (!contextData.isReadOnly)
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: onDelete,
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      size: 19,
                      color: theme.resolveErrorColor(context),
                    ),
                  )
                else if (onOpen != null)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: 8),
                    child: Icon(
                      Icons.download_rounded,
                      size: 18,
                      color: theme.resolvePrimaryColor(context),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FormioReadOnlyEmptyFileBox extends StatelessWidget {
  const _FormioReadOnlyEmptyFileBox({required this.theme});

  final FormioThemeData theme;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(theme.inputBorderRadius);
    return Container(
      padding: theme.contentPadding,
      decoration: BoxDecoration(
        color: theme.resolveDisabledFillColor(context),
        borderRadius: radius,
        border: Border.all(color: theme.resolveBorderColor(context)),
      ),
      child: Text(
        '—',
        style: theme.effectiveInputTextStyle(context, isReadOnly: true),
      ),
    );
  }
}
