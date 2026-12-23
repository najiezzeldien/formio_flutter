import 'package:material_ui/material_ui.dart';

import '../controller/formio_controller.dart';
import '../core/western_digits_normalizer.dart';
import '../localization/formio_localizations.dart';
import '../models/formio_component_schema.dart';
import '../theme/formio_theme.dart';

/// Multi-step Wizard header and navigation footer rendered automatically when a
/// `FormioSchema` declares `display: "wizard"`.
class FormioWizardStepper extends StatelessWidget {
  /// Creates a wizard stepper bound to [controller] and [pages].
  const FormioWizardStepper({
    required this.controller,
    required this.pages,
    required this.activeStep,
    required this.child,
    required this.onSubmit,
    super.key,
  });

  /// Form controller coordinating per-step validation and active step index.
  final FormioController controller;

  /// Ordered wizard page panel definitions.
  final List<FormioComponentSchema> pages;

  /// Current 0-based active wizard step index.
  final int activeStep;

  /// Active page body widget.
  final Widget child;

  /// Invoked when the user presses Submit on the final wizard step.
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final loc = FormioLocalizations.of(context);
    final formTheme = FormioTheme.of(context);
    final scheme = Theme.of(context).colorScheme;
    final primary = formTheme.primaryColor ?? scheme.primary;
    final isFirst = activeStep <= 0;
    final isLast = activeStep >= pages.length - 1;
    final progress = pages.isEmpty ? 1.0 : (activeStep + 1) / pages.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          padding: const EdgeInsetsDirectional.all(14),
          decoration: BoxDecoration(
            color: formTheme.surfaceColor ?? scheme.surface,
            borderRadius: BorderRadius.circular(formTheme.panelBorderRadius),
            border: Border.all(
              color: formTheme.borderColor ?? scheme.outlineVariant,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      pages[activeStep].label.isNotEmpty
                          ? pages[activeStep].label
                          : loc.formatStepIndicator(
                              activeStep + 1,
                              pages.length,
                            ),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                  Text(
                    loc.formatStepIndicator(activeStep + 1, pages.length),
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: primary,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 6,
                  color: primary,
                  backgroundColor: primary.withValues(alpha: 0.14),
                ),
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: List<Widget>.generate(pages.length, (index) {
                    final completed = index < activeStep;
                    final current = index == activeStep;
                    final stepNumber = WesternDigitsNormalizer.normalize(
                      (index + 1).toString(),
                    );
                    return Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(999),
                        onTap: () => controller.jumpToWizardStep(
                          index,
                          localizations: loc,
                        ),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsetsDirectional.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            color: current
                                ? primary
                                : (completed
                                    ? primary.withValues(alpha: 0.12)
                                    : scheme.surfaceContainerLow),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              if (completed)
                                Icon(
                                  Icons.check_rounded,
                                  size: 15,
                                  color: primary,
                                )
                              else
                                Text(
                                  stepNumber,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: current
                                        ? scheme.onPrimary
                                        : scheme.onSurfaceVariant,
                                  ),
                                ),
                              if (pages[index].label.isNotEmpty) ...<Widget>[
                                const SizedBox(width: 6),
                                Text(
                                  pages[index].label,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: current
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: current
                                        ? scheme.onPrimary
                                        : (completed
                                            ? primary
                                            : scheme.onSurfaceVariant),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: formTheme.fieldSpacing),
        child,
        SizedBox(height: formTheme.fieldSpacing * 1.25),
        Row(
          children: <Widget>[
            if (!isFirst) ...<Widget>[
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: controller.previousWizardStep,
                  icon: const Icon(Icons.arrow_back_rounded, size: 18),
                  label: Text(loc.previousLabel),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsetsDirectional.symmetric(
                      vertical: 14,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        formTheme.inputBorderRadius,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              flex: 2,
              child: FilledButton.icon(
                onPressed: controller.readOnly
                    ? (isLast
                        ? null
                        : () => controller.nextWizardStep(localizations: loc))
                    : () {
                        if (isLast) {
                          onSubmit();
                        } else {
                          controller.nextWizardStep(localizations: loc);
                        }
                      },
                icon: Icon(
                  isLast
                      ? Icons.check_circle_outline
                      : Icons.arrow_forward_rounded,
                  size: 18,
                ),
                label: Text(isLast ? loc.submitLabel : loc.nextLabel),
                style: FilledButton.styleFrom(
                  backgroundColor: formTheme.primaryColor,
                  padding: const EdgeInsetsDirectional.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                      formTheme.inputBorderRadius,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
