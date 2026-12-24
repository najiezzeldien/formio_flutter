import 'package:material_ui/material_ui.dart';

import '../models/formio_component_schema.dart';
import '../theme/formio_theme.dart';

/// Standard decorative wrapper rendering a Form.io component's label, required
/// indicator, tooltip trigger, helper description, and validation error text.
class FormioFieldChrome extends StatelessWidget {
  /// Creates a chrome wrapper around [child] for [component].
  const FormioFieldChrome({
    required this.component,
    required this.child,
    this.errorText,
    this.isRequiredOverride,
    this.suppressLabel = false,
    super.key,
  });

  /// Metadata providing label, required asterisk, tooltip, and description.
  final FormioComponentSchema component;

  /// Interactive control rendered inside the chrome.
  final Widget child;

  /// Active localized error message displayed beneath [child].
  final String? errorText;

  /// Optional dynamic override for the required `*` indicator.
  final bool? isRequiredOverride;

  /// Whether to suppress the header label row (used by inline checkboxes/switches).
  final bool suppressLabel;

  @override
  Widget build(BuildContext context) {
    final formTheme = FormioTheme.of(context);
    final materialTheme = Theme.of(context);
    final showLabel =
        !suppressLabel &&
        !component.hideLabel &&
        component.label.trim().isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (showLabel) ...<Widget>[
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Flexible(
                child: Text(
                  component.label,
                  style:
                      formTheme.labelTextStyle ??
                      materialTheme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
              if (isRequiredOverride ??
                  component.validation.required) ...<Widget>[
                const SizedBox(width: 4),
                Text(
                  '*',
                  style: TextStyle(
                    color:
                        formTheme.requiredIndicatorColor ??
                        materialTheme.colorScheme.error,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
              if (component.tooltip.trim().isNotEmpty) ...<Widget>[
                const SizedBox(width: 6),
                Tooltip(
                  message: component.tooltip,
                  triggerMode: TooltipTriggerMode.tap,
                  child: Icon(
                    Icons.info_outline_rounded,
                    size: 16,
                    color: materialTheme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
        ],
        child,
        if (component.description.trim().isNotEmpty) ...<Widget>[
          const SizedBox(height: 5),
          Text(
            component.description,
            style:
                formTheme.descriptionTextStyle ??
                materialTheme.textTheme.bodySmall,
          ),
        ],
        if (errorText != null && errorText!.trim().isNotEmpty) ...<Widget>[
          const SizedBox(height: 5),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(
                Icons.error_outline_rounded,
                size: 15,
                color: formTheme.errorColor ?? materialTheme.colorScheme.error,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  errorText!,
                  style:
                      formTheme.errorTextStyle ??
                      materialTheme.textTheme.bodySmall?.copyWith(
                        color: materialTheme.colorScheme.error,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
