import 'package:formio_flutter/formio_flutter.dart';
import 'package:material_ui/material_ui.dart';

/// Custom 5-star interactive rating component registered via
/// [FormioComponentRegistry.withKeyBuilder] to showcase 1-line UI overrides.
class StarRatingField extends StatelessWidget {
  /// Creates a star rating field bound to [contextData].
  const StarRatingField({required this.contextData, super.key});

  /// Form.io component build context supplying current rating and `onChanged`.
  final FormioComponentBuildContext contextData;

  @override
  Widget build(BuildContext context) {
    final raw = contextData.fieldState.value;
    final currentRating = (int.tryParse(raw?.toString() ?? '') ?? 0).clamp(
      0,
      5,
    );
    final scheme = Theme.of(context).colorScheme;

    return FormioFieldChrome(
      component: contextData.component,
      errorText: contextData.fieldState.errorText,
      child: Container(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: 14,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          color:
              contextData.theme.inputFillColor ?? scheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(
            contextData.theme.inputBorderRadius,
          ),
          border: Border.all(
            color: contextData.theme.borderColor ?? scheme.outlineVariant,
          ),
        ),
        child: Row(
          children: <Widget>[
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List<Widget>.generate(5, (index) {
                    final starValue = index + 1;
                    final filled = starValue <= currentRating;
                    final label = WesternDigitsNormalizer.normalize(
                      '$starValue / 5',
                    );
                    return IconButton(
                      tooltip: label,
                      isSelected: filled,
                      onPressed: contextData.isReadOnly
                          ? null
                          : () => contextData.onChanged(starValue),
                      icon: Icon(
                        filled
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        color: filled
                            ? Colors.amber.shade700
                            : scheme.onSurfaceVariant,
                        size: 30,
                      ),
                    );
                  }),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: 10,
                vertical: 4,
              ),
              decoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '${WesternDigitsNormalizer.normalize(currentRating.toString())} / 5',
                textDirection: TextDirection.ltr,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
