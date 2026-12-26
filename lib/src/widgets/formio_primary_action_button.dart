import 'package:material_ui/material_ui.dart';

import '../theme/formio_theme.dart';

/// Reusable primary action button supporting both Material 3 `FilledButton` and
/// custom `FormioThemeData.primaryButtonGradient` decorations.
class FormioPrimaryActionButton extends StatelessWidget {
  /// Creates a themed primary Form.io action button.
  const FormioPrimaryActionButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.expandWidth = false,
    this.isLoading = false,
    super.key,
  });

  /// Button caption text.
  final String label;

  /// Tap callback, or `null` when disabled.
  final VoidCallback? onPressed;

  /// Optional leading icon.
  final IconData? icon;

  /// Whether the button expands horizontally to fill its parent constraint.
  final bool expandWidth;

  /// Whether an asynchronous submission is in progress, disabling taps and
  /// rendering a compact inline progress spinner.
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final theme = FormioTheme.of(context);
    final radius = BorderRadius.circular(theme.inputBorderRadius);
    final foreground = theme.resolveOnPrimaryColor(context);
    final textStyle = theme.effectiveButtonTextStyle(
      context,
      foregroundColor: foreground,
    );
    final effectiveOnPressed = isLoading ? null : onPressed;

    if (theme.primaryButtonGradient != null) {
      return Opacity(
        opacity: effectiveOnPressed != null ? 1.0 : (isLoading ? 0.85 : 0.5),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: theme.primaryButtonGradient,
            borderRadius: radius,
            boxShadow: effectiveOnPressed == null
                ? null
                : theme.primaryButtonBoxShadow,
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: radius,
              onTap: effectiveOnPressed,
              child: Padding(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                child: Row(
                  mainAxisSize: expandWidth
                      ? MainAxisSize.max
                      : MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    if (isLoading) ...<Widget>[
                      SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: foreground,
                        ),
                      ),
                      const SizedBox(width: 8),
                    ] else if (icon != null) ...<Widget>[
                      Icon(icon, color: foreground, size: 18),
                      const SizedBox(width: 6),
                    ],
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textStyle,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    final buttonStyle = FilledButton.styleFrom(
      backgroundColor: theme.resolvePrimaryColor(context),
      foregroundColor: foreground,
      textStyle: textStyle,
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 22,
        vertical: 14,
      ),
      shape: RoundedRectangleBorder(borderRadius: radius),
    );

    if (isLoading) {
      return FilledButton.icon(
        onPressed: null,
        style: buttonStyle,
        icon: const SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(strokeWidth: 2.2),
        ),
        label: Text(label),
      );
    }

    if (icon != null) {
      return FilledButton.icon(
        onPressed: effectiveOnPressed,
        style: buttonStyle,
        icon: Icon(icon, size: 18),
        label: Text(label),
      );
    }

    return FilledButton(
      onPressed: effectiveOnPressed,
      style: buttonStyle,
      child: Text(label),
    );
  }
}
