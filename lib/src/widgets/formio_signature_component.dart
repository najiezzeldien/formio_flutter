import 'dart:convert';

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../core/western_digits_normalizer.dart';
import '../registry/formio_component_build_context.dart';
import 'formio_field_chrome.dart';

/// Pure-Flutter zero-dependency touch/stylus signature pad for Form.io
/// `signature` components.
///
/// Serializes strokes deterministically as a lightweight base64 `image/svg+xml`
/// data URI—consuming minimal RAM without heavy native canvas bridges.
class FormioSignatureComponent extends StatefulWidget {
  /// Creates a signature pad component.
  const FormioSignatureComponent({
    required this.contextData,
    this.suppressChrome = false,
    super.key,
  });

  /// Component build context supplying schema, state, theme, and callbacks.
  final FormioComponentBuildContext contextData;

  /// Whether to render only the signature box without [FormioFieldChrome].
  final bool suppressChrome;

  @override
  State<FormioSignatureComponent> createState() =>
      _FormioSignatureComponentState();
}

class _FormioSignatureComponentState extends State<FormioSignatureComponent> {
  final _SignatureInk _ink = _SignatureInk();
  Size _canvasSize = const Size(320, 140);

  List<List<Offset>> get _strokes => _ink.strokes;

  @override
  void dispose() {
    _ink.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant FormioSignatureComponent oldWidget) {
    super.didUpdateWidget(oldWidget);
    final val = widget.contextData.fieldState.value;
    final previous = oldWidget.contextData.fieldState.value;
    final clearedExternally =
        (previous != null && previous.toString().isNotEmpty) &&
        (val == null || val.toString().isEmpty);
    if (clearedExternally) {
      _ink.clear();
    }
  }

  void _startStroke(Offset localPosition) {
    if (widget.contextData.isReadOnly) return;
    final wasEmpty = _ink.isEmpty;
    _ink.begin(localPosition);
    if (wasEmpty) setState(() {});
  }

  void _appendPoint(Offset localPosition) {
    if (widget.contextData.isReadOnly) return;
    _ink.extend(localPosition);
  }

  void _handlePanStart(DragStartDetails details) =>
      _startStroke(details.localPosition);

  void _handlePanUpdate(DragUpdateDetails details) =>
      _appendPoint(details.localPosition);

  void _handlePanEnd(DragEndDetails details) => _commitSignature();

  static String _colorToHex(Color color) {
    final r = (color.r * 255.0).round().clamp(0, 255);
    final g = (color.g * 255.0).round().clamp(0, 255);
    final b = (color.b * 255.0).round().clamp(0, 255);
    final rh = r.toRadixString(16).padLeft(2, '0');
    final gh = g.toRadixString(16).padLeft(2, '0');
    final bh = b.toRadixString(16).padLeft(2, '0');
    return '#$rh$gh$bh';
  }

  void _commitSignature() {
    if (_strokes.isEmpty) {
      widget.contextData.onChanged(null);
      return;
    }
    final width = WesternDigitsNormalizer.normalize(
      _canvasSize.width.round().toString(),
    );
    final height = WesternDigitsNormalizer.normalize(
      _canvasSize.height.round().toString(),
    );
    final pathBuffer = StringBuffer();
    for (final stroke in _strokes) {
      if (stroke.isEmpty) continue;
      final firstX = stroke.first.dx.toStringAsFixed(1);
      final firstY = stroke.first.dy.toStringAsFixed(1);
      pathBuffer.write('M$firstX $firstY');
      for (var i = 1; i < stroke.length; i++) {
        final px = stroke[i].dx.toStringAsFixed(1);
        final py = stroke[i].dy.toStringAsFixed(1);
        pathBuffer.write(' L$px $py');
      }
      pathBuffer.write(' ');
    }
    final customInk = widget.contextData.theme.signatureInkColor;
    final strokeHex = customInk != null ? _colorToHex(customInk) : '#111827';
    final svg =
        '<svg xmlns="http://www.w3.org/2000/svg" '
        'width="$width" height="$height" viewBox="0 0 $width $height">'
        '<path d="${pathBuffer.toString().trim()}" '
        'fill="none" stroke="$strokeHex" stroke-width="2.2" '
        'stroke-linecap="round" stroke-linejoin="round"/></svg>';
    final encoded = base64Encode(utf8.encode(svg));
    widget.contextData.onChanged('data:image/svg+xml;base64,$encoded');
  }

  void _clear() {
    _ink.clear();
    setState(() {});
    widget.contextData.onChanged(null);
  }

  @override
  Widget build(BuildContext context) {
    final ctx = widget.contextData;
    final theme = ctx.theme;
    final scheme = Theme.of(context).colorScheme;
    final hasExistingValue =
        ctx.fieldState.value != null &&
        ctx.fieldState.value.toString().isNotEmpty;
    final hasError = ctx.fieldState.errorText != null;
    final isReadOnly = ctx.isReadOnly;

    final pad = Semantics(
      container: true,
      label: ctx.component.label.isNotEmpty
          ? ctx.component.label
          : ctx.localizations.signatureHint,
      hint: ctx.localizations.signatureHint,
      value: hasExistingValue ? '✓' : null,
      child: Container(
        height: 148,
        decoration: BoxDecoration(
          color: isReadOnly
              ? theme.resolveDisabledFillColor(context)
              : theme.resolveInputFillColor(context),
          borderRadius: BorderRadius.circular(theme.inputBorderRadius),
          border: Border.all(
            color: hasError
                ? theme.resolveErrorColor(context)
                : (isReadOnly
                      ? theme.resolveDisabledBorderColor(context)
                      : theme.resolveBorderColor(context)),
            width: hasError ? 1.4 : 1.0,
          ),
        ),
        child: Stack(
          children: <Widget>[
            LayoutBuilder(
              builder: (boxContext, constraints) {
                _canvasSize = Size(constraints.maxWidth, constraints.maxHeight);
                return RawGestureDetector(
                  behavior: HitTestBehavior.opaque,
                  gestures: <Type, GestureRecognizerFactory>{
                    _ImmediatePanGestureRecognizer:
                        GestureRecognizerFactoryWithHandlers<
                          _ImmediatePanGestureRecognizer
                        >(_ImmediatePanGestureRecognizer.new, (recognizer) {
                          final interactive = !isReadOnly;
                          recognizer
                            ..dragStartBehavior = DragStartBehavior.down
                            ..onStart = interactive ? _handlePanStart : null
                            ..onUpdate = interactive ? _handlePanUpdate : null
                            ..onEnd = interactive ? _handlePanEnd : null;
                        }),
                  },
                  child: MouseRegion(
                    cursor: isReadOnly
                        ? SystemMouseCursors.basic
                        : SystemMouseCursors.precise,
                    child: RepaintBoundary(
                      child: CustomPaint(
                        size: Size.infinite,
                        painter: _SignaturePainter(
                          ink: _ink,
                          inkColor: theme.signatureInkColor ?? scheme.onSurface,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
            if (_strokes.isEmpty && !hasExistingValue)
              IgnorePointer(
                child: Center(
                  child: Text(
                    ctx.localizations.signatureHint,
                    style: theme.effectiveHintTextStyle(context),
                  ),
                ),
              ),
            if (_strokes.isEmpty && hasExistingValue)
              IgnorePointer(
                child: Center(
                  child: Icon(
                    Icons.verified_rounded,
                    color: theme.resolvePrimaryColor(context),
                    size: 32,
                  ),
                ),
              ),
            if ((_strokes.isNotEmpty || hasExistingValue) && !isReadOnly)
              PositionedDirectional(
                top: 6,
                end: 6,
                child: TextButton.icon(
                  onPressed: _clear,
                  icon: const Icon(Icons.refresh_rounded, size: 16),
                  label: Text(
                    ctx.localizations.clearLabel,
                    style: theme.effectiveButtonTextStyle(
                      context,
                      foregroundColor: theme.resolvePrimaryColor(context),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );

    if (widget.suppressChrome) return pad;

    return FormioFieldChrome(
      component: ctx.component,
      errorText: ctx.fieldState.errorText,
      isRequiredOverride: ctx.fieldState.isRequired,
      child: pad,
    );
  }
}

/// Pan recognizer that claims the gesture arena on pointer-down so vertical
/// signature strokes are never stolen by an enclosing scroll view.
class _ImmediatePanGestureRecognizer extends PanGestureRecognizer {
  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }
}

/// Stroke buffer that repaints the canvas directly through
/// [CustomPainter.repaint], avoiding a widget rebuild on every pointer move.
class _SignatureInk extends ChangeNotifier {
  final List<List<Offset>> strokes = <List<Offset>>[];

  bool get isEmpty => strokes.isEmpty;

  void begin(Offset point) {
    strokes.add(<Offset>[point]);
    notifyListeners();
  }

  void extend(Offset point) {
    if (strokes.isEmpty) return;
    final stroke = strokes.last;
    if ((stroke.last - point).distanceSquared < 1.0) return;
    stroke.add(point);
    notifyListeners();
  }

  void clear() {
    if (strokes.isEmpty) return;
    strokes.clear();
    notifyListeners();
  }
}

class _SignaturePainter extends CustomPainter {
  _SignaturePainter({required this.ink, required this.inkColor})
    : super(repaint: ink);

  final _SignatureInk ink;
  final Color inkColor;

  List<List<Offset>> get strokes => ink.strokes;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = inkColor
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    for (final stroke in strokes) {
      if (stroke.isEmpty) continue;
      if (stroke.length == 1) {
        canvas.drawCircle(stroke.first, 1.2, paint..style = PaintingStyle.fill);
        paint.style = PaintingStyle.stroke;
        continue;
      }
      final path = Path()..moveTo(stroke.first.dx, stroke.first.dy);
      for (var i = 1; i < stroke.length; i++) {
        path.lineTo(stroke[i].dx, stroke[i].dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SignaturePainter oldDelegate) =>
      oldDelegate.ink != ink || oldDelegate.inkColor != inkColor;
}
