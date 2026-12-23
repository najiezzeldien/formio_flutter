import '../models/formio_component_schema.dart';
import 'formio_file_data.dart';

/// Host-supplied adapter handling file picking and previewing for Form.io
/// `file` components without forcing `file_picker` or `image_picker` into apps
/// that do not need them.
abstract interface class FormioFileAdapter {
  /// Prompts the user to pick one or more files for [component].
  ///
  /// Returns an empty list if the user cancels the picker.
  Future<List<FormioFileData>> pickFiles({
    required FormioComponentSchema component,
    required bool allowMultiple,
  });

  /// Opens or previews an attached [file] when tapped by the user.
  Future<void> openFile(FormioFileData file);
}
