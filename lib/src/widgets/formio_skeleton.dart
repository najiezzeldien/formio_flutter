import 'package:material_ui/material_ui.dart';

import '../theme/formio_theme.dart';

/// Zero-dependency animated placeholder skeleton displayed while a remote
/// Form.io schema is loading over the network.
class FormioSkeleton extends StatefulWidget {
  /// Creates an animated form loading skeleton with [fieldCount] rows.
  const FormioSkeleton({
    this.fieldCount = 4,
    this.padding = const EdgeInsetsDirectional.all(16),
    super.key,
  }) : assert(fieldCount >= 1);

  /// Number of simulated label + input field placeholders to render.
  final int fieldCount;

  /// Outer padding applied around the skeleton stack.
  final EdgeInsetsGeometry padding;

  @override
  State<FormioSkeleton> createState() => _FormioSkeletonState();
}

class _FormioSkeletonState extends State<FormioSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final formTheme = FormioTheme.of(context);
    final scheme = Theme.of(context).colorScheme;

    return AnimatedBuilder(
      animation: _pulseController,
      builder: (animContext, _) {
        final alpha = 0.25 + (_pulseController.value * 0.35);
        final barColor = scheme.surfaceContainerHighest.withValues(
          alpha: alpha,
        );

        return Padding(
          padding: widget.padding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              for (var i = 0; i < widget.fieldCount; i++)
                _FormioSkeletonFieldRow(
                  index: i,
                  isLast: i == widget.fieldCount - 1,
                  barColor: barColor,
                  fieldSpacing: formTheme.fieldSpacing,
                  inputBorderRadius: formTheme.inputBorderRadius,
                ),
            ],
          ),
        );
      },
    );
  }
}

class _FormioSkeletonFieldRow extends StatelessWidget {
  const _FormioSkeletonFieldRow({
    required this.index,
    required this.isLast,
    required this.barColor,
    required this.fieldSpacing,
    required this.inputBorderRadius,
  });

  final int index;
  final bool isLast;
  final Color barColor;
  final double fieldSpacing;
  final double inputBorderRadius;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsetsDirectional.only(bottom: isLast ? 0 : fieldSpacing),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 110 + ((index % 3) * 36.0),
            height: 13,
            decoration: BoxDecoration(
              color: barColor,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            height: isLast ? 84 : 48,
            decoration: BoxDecoration(
              color: barColor,
              borderRadius: BorderRadius.circular(inputBorderRadius),
            ),
          ),
        ],
      ),
    );
  }
}
