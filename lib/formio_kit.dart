/// High-performance, customizable Form.io dynamic form renderer, multi-step
/// wizard engine, pure-Dart JSONLogic evaluator, and zero-latency submission
/// viewer for Flutter.
///
/// Architected by Naji Ezzeldien (`najiezzeldien`) with `O(1)` per-field
/// reactive state isolation, exact [FormioDecimal] monetary math, bilingual
/// `ar`/`en` RTL/LTR support, Western numeral normalization (`0123456789`), and
/// full extensibility via [FormioComponentRegistry].
///
/// ```dart
/// final schema = FormioSchema.fromJsonString(jsonString);
///
/// FormioForm(
///   schema: schema,
///   showDefaultSubmitButton: true,
///   onSubmit: (submissionData) async {
///     // Async Future automatically locks the submit button & shows a spinner
///     // while sending validated submissionData to your backend API.
///   },
/// );
/// ```
library;

export 'src/controller/formio_controller.dart';
export 'src/controller/formio_field_state.dart';
export 'src/core/formio_currency_preset.dart';
export 'src/core/formio_decimal.dart';
export 'src/core/formio_rounding_mode.dart';
export 'src/core/formio_tafqeet.dart';
export 'src/core/formio_timezone.dart';
export 'src/core/western_digits_input_formatter.dart';
export 'src/core/western_digits_normalizer.dart';
export 'src/engine/formio_custom_function.dart';
export 'src/engine/formio_expression_evaluator.dart';
export 'src/engine/formio_file_adapter.dart';
export 'src/engine/formio_file_data.dart';
export 'src/engine/formio_network_adapter.dart';
export 'src/engine/formio_validator.dart';
export 'src/engine/json_logic_evaluator.dart';
export 'src/localization/formio_localizations.dart';
export 'src/localization/formio_localizations_delegate.dart';
export 'src/models/formio_column_definition.dart';
export 'src/models/formio_component_schema.dart';
export 'src/models/formio_conditional_rule.dart';
export 'src/models/formio_decimal_serialization.dart';
export 'src/models/formio_display_mode.dart';
export 'src/models/formio_persistence_mode.dart';
export 'src/models/formio_schema.dart';
export 'src/models/formio_select_option.dart';
export 'src/models/formio_submit_callback.dart';
export 'src/models/formio_validation_result.dart';
export 'src/models/formio_validation_rules.dart';
export 'src/models/formio_viewer_field_data.dart';
export 'src/registry/formio_component_build_context.dart';
export 'src/registry/formio_component_registry.dart';
export 'src/theme/formio_data_grid_presentation.dart';
export 'src/theme/formio_file_presentation.dart';
export 'src/theme/formio_radio_layout.dart';
export 'src/theme/formio_select_presentation.dart';
export 'src/theme/formio_style_scope.dart';
export 'src/theme/formio_survey_presentation.dart';
export 'src/theme/formio_theme.dart';
export 'src/theme/formio_theme_data.dart';
export 'src/theme/formio_visual_style.dart';
export 'src/widgets/formio_choice_component.dart';
export 'src/widgets/formio_data_grid_component.dart';
export 'src/widgets/formio_date_time_component.dart';
export 'src/widgets/formio_field_chrome.dart';
export 'src/widgets/formio_file_component.dart';
export 'src/widgets/formio_form.dart';
export 'src/widgets/formio_layout_component.dart';
export 'src/widgets/formio_number_component.dart';
export 'src/widgets/formio_primary_action_button.dart';
export 'src/widgets/formio_signature_component.dart';
export 'src/widgets/formio_skeleton.dart';
export 'src/widgets/formio_submission_viewer.dart';
export 'src/widgets/formio_text_component.dart';
export 'src/widgets/formio_wizard_stepper.dart';
