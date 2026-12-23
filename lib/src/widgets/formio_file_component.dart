import 'package:material_ui/material_ui.dart';

import '../core/western_digits_normalizer.dart';
import '../engine/formio_file_data.dart';
import '../registry/formio_component_build_context.dart';
import 'formio_field_chrome.dart';

/// Built-in renderer for Form.io `file` attachment components delegating I/O
/// to `FormioFileAdapter`.
class FormioFileComponent extends StatelessWidget {
  /// Creates a file attachment Form.io component.
  const FormioFileComponent({required this.contextData, super.key});

  /// Component build context supplying schema, state, adapter, and callbacks.
  final FormioComponentBuildContext contextData;

  List<FormioFileData> _parseFiles(Object? raw) {
    if (raw is List) {
      final parsed = <FormioFileData>[];
      for (final item in raw) {
        if (item is FormioFileData) {
          parsed.add(item);
        } else if (item is Map) {
          parsed.add(
            FormioFileData.fromJson(
              item.map((k, v) => MapEntry<String, Object?>(k.toString(), v)),
            ),
          );
        }
      }
      return parsed;
    }
    return const <FormioFileData>[];
  }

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
    final files = _parseFiles(contextData.fieldState.value);
    final scheme = Theme.of(context).colorScheme;
    final canPick = !contextData.isReadOnly && contextData.fileAdapter != null;

    return FormioFieldChrome(
      component: comp,
      errorText: contextData.fieldState.errorText,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (!contextData.isReadOnly)
            OutlinedButton.icon(
              onPressed: canPick ? _pickFiles : null,
              icon: const Icon(Icons.attach_file_rounded, size: 18),
              label: Text(
                comp.placeholder.isNotEmpty
                    ? comp.placeholder
                    : contextData.localizations.attachFileLabel,
              ),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(
                    contextData.theme.inputBorderRadius,
                  ),
                ),
              ),
            ),
          if (files.isNotEmpty) ...<Widget>[
            const SizedBox(height: 8),
            ...files.asMap().entries.map((entry) {
              final index = entry.key;
              final file = entry.value;
              return Padding(
                padding: const EdgeInsetsDirectional.only(bottom: 6),
                child: Material(
                  color:
                      contextData.theme.surfaceColor ??
                      scheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(
                    contextData.theme.inputBorderRadius,
                  ),
                  child: ListTile(
                    dense: true,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        contextData.theme.inputBorderRadius,
                      ),
                      side: BorderSide(
                        color:
                            contextData.theme.borderColor ??
                            scheme.outlineVariant,
                      ),
                    ),
                    leading: Icon(
                      Icons.insert_drive_file_outlined,
                      color: contextData.theme.primaryColor ?? scheme.primary,
                    ),
                    title: Text(
                      file.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      _formatBytes(file.sizeBytes),
                      textDirection: TextDirection.ltr,
                    ),
                    onTap: contextData.fileAdapter == null
                        ? null
                        : () => contextData.fileAdapter!.openFile(file),
                    trailing: contextData.isReadOnly
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.delete_outline_rounded),
                            onPressed: () {
                              final updated = List<FormioFileData>.of(files)
                                ..removeAt(index);
                              contextData.onChanged(
                                updated
                                    .map((f) => f.toJson())
                                    .toList(growable: false),
                              );
                            },
                          ),
                  ),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}
