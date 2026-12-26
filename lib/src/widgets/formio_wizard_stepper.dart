import 'package:material_ui/material_ui.dart';

import '../controller/formio_controller.dart';
import '../core/western_digits_normalizer.dart';
import '../localization/formio_localizations.dart';
import '../models/formio_component_schema.dart';
import '../theme/formio_theme.dart';
import 'formio_primary_action_button.dart';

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
    final formTheme = FormioTheme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        _FormioWizardHeaderCard(
          controller: controller,
          pages: pages,
          activeStep: activeStep,
        ),
        SizedBox(height: formTheme.fieldSpacing),
        child,
        SizedBox(height: formTheme.fieldSpacing * 1.25),
        _FormioWizardNavigationBar(
          controller: controller,
          pages: pages,
          activeStep: activeStep,
          onSubmit: onSubmit,
        ),
      ],
    );
  }
}

class _FormioWizardHeaderCard extends StatelessWidget {
  const _FormioWizardHeaderCard({
    required this.controller,
    required this.pages,
    required this.activeStep,
  });

  final FormioController controller;
  final List<FormioComponentSchema> pages;
  final int activeStep;

  @override
  Widget build(BuildContext context) {
    final loc = FormioLocalizations.of(context);
    final formTheme = FormioTheme.of(context);
    final primary = formTheme.resolvePrimaryColor(context);
    final progress = pages.isEmpty ? 1.0 : (activeStep + 1) / pages.length;

    return Container(
      padding: const EdgeInsetsDirectional.all(14),
      decoration: BoxDecoration(
        color: formTheme.resolveSurfaceColor(context),
        borderRadius: BorderRadius.circular(formTheme.panelBorderRadius),
        border: Border.all(color: formTheme.resolveBorderColor(context)),
        boxShadow: formTheme.panelBoxShadow,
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
                      : loc.formatStepIndicator(activeStep + 1, pages.length),
                  style: formTheme.effectivePanelTitleTextStyle(context),
                ),
              ),
              Text(
                loc.formatStepIndicator(activeStep + 1, pages.length),
                style: formTheme.applyFont(
                  Theme.of(context).textTheme.labelMedium
                      ?.copyWith(color: primary, fontWeight: FontWeight.w700),
                  overrideExistingFamily: true,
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
          ValueListenableBuilder<bool>(
            valueListenable: controller.isSubmittingListenable,
            builder: (chipContext, isSubmitting, _) => Wrap(
              runSpacing: 8,
              children: <Widget>[
                for (var i = 0; i < pages.length; i++)
                  _FormioWizardStepChip(
                    index: i,
                    label: pages[i].label,
                    isCompleted: i < activeStep,
                    isCurrent: i == activeStep,
                    onTap: isSubmitting
                        ? null
                        : () => controller.jumpToWizardStep(
                            i,
                            localizations: loc,
                          ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FormioWizardStepChip extends StatelessWidget {
  const _FormioWizardStepChip({
    required this.index,
    required this.label,
    required this.isCompleted,
    required this.isCurrent,
    required this.onTap,
  });

  final int index;
  final String label;
  final bool isCompleted;
  final bool isCurrent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final formTheme = FormioTheme.of(context);
    final scheme = Theme.of(context).colorScheme;
    final primary = formTheme.resolvePrimaryColor(context);
    final onPrimary = formTheme.resolveOnPrimaryColor(context);
    final stepNumber = WesternDigitsNormalizer.normalize(
      (index + 1).toString(),
    );
    final baseChipStyle = formTheme.applyFont(
      (Theme.of(context).textTheme.labelMedium ?? const TextStyle()).copyWith(
        fontSize: 12,
      ),
      overrideExistingFamily: true,
    );

    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: 12,
            vertical: 6,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: isCurrent
                ? primary
                : (isCompleted
                      ? primary.withValues(alpha: 0.12)
                      : scheme.surfaceContainerLow),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (isCompleted)
                Icon(Icons.check_rounded, size: 15, color: primary)
              else
                Text(
                  stepNumber,
                  style: baseChipStyle.copyWith(
                    fontWeight: FontWeight.w700,
                    color: isCurrent ? onPrimary : scheme.onSurfaceVariant,
                  ),
                ),
              if (label.isNotEmpty) ...<Widget>[
                const SizedBox(width: 6),
                Text(
                  label,
                  style: baseChipStyle.copyWith(
                    fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w500,
                    color: isCurrent
                        ? onPrimary
                        : (isCompleted ? primary : scheme.onSurfaceVariant),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _FormioWizardNavigationBar extends StatelessWidget {
  const _FormioWizardNavigationBar({
    required this.controller,
    required this.pages,
    required this.activeStep,
    required this.onSubmit,
  });

  final FormioController controller;
  final List<FormioComponentSchema> pages;
  final int activeStep;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final loc = FormioLocalizations.of(context);
    final formTheme = FormioTheme.of(context);
    final isFirst = activeStep <= 0;
    final isLast = activeStep >= pages.length - 1;

    return ValueListenableBuilder<bool>(
      valueListenable: controller.isSubmittingListenable,
      builder: (navContext, isSubmitting, _) {
        return Row(
          children: <Widget>[
            if (!isFirst) ...<Widget>[
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: isSubmitting
                      ? null
                      : controller.previousWizardStep,
                  icon: const Icon(Icons.arrow_back_rounded, size: 18),
                  label: Text(loc.previousLabel),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: formTheme.resolvePrimaryColor(navContext),
                    side: BorderSide(
                      color: formTheme.resolveBorderColor(navContext),
                    ),
                    textStyle: formTheme.effectiveButtonTextStyle(navContext),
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
              child: FormioPrimaryActionButton(
                expandWidth: true,
                isLoading: isLast && isSubmitting,
                label: isLast ? loc.submitLabel : loc.nextLabel,
                icon: isLast
                    ? Icons.check_circle_outline
                    : Icons.arrow_forward_rounded,
                onPressed: isSubmitting
                    ? null
                    : (controller.readOnly
                          ? (isLast
                                ? null
                                : () => controller.nextWizardStep(
                                    localizations: loc,
                                  ))
                          : () {
                              if (isLast) {
                                onSubmit();
                              } else {
                                controller.nextWizardStep(localizations: loc);
                              }
                            }),
              ),
            ),
          ],
        );
      },
    );
  }
}
