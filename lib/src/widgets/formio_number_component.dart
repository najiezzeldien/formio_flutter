import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/formio_currency_preset.dart';
import '../core/formio_decimal.dart';
import '../core/western_digits_input_formatter.dart';
import '../registry/formio_component_build_context.dart';
import 'formio_field_chrome.dart';

/// Built-in renderer for Form.io `number` and `currency` components backed by
/// exact [FormioDecimal] arithmetic and Western digits (`0123456789`).
class FormioNumberComponent extends StatefulWidget {
  /// Creates an exact numeric or currency input component.
  const FormioNumberComponent({
    required this.contextData,
    this.focusNode,
    this.suppressChrome = false,
    super.key,
  });

  /// Component build context supplying schema, state, theme, and callbacks.
  final FormioComponentBuildContext contextData;

  /// Optional external focus node managed by `FormioController`.
  final FocusNode? focusNode;

  /// Whether to render only the bare input field without [FormioFieldChrome].
  final bool suppressChrome;

  @override
  State<FormioNumberComponent> createState() => _FormioNumberComponentState();
}

class _FormioNumberComponentState extends State<FormioNumberComponent> {
  late final TextEditingController _textController;
  FocusNode? _ownedFocusNode;

  FocusNode get _effectiveFocusNode =>
      widget.focusNode ?? (_ownedFocusNode ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(
      text: _formatForInput(widget.contextData.fieldState.value),
    );
    _effectiveFocusNode.addListener(_handleFocusChange);
  }

  @override
  void didUpdateWidget(covariant FormioNumberComponent oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _ownedFocusNode)?.removeListener(
        _handleFocusChange,
      );
      _effectiveFocusNode.addListener(_handleFocusChange);
    }
    if (!_effectiveFocusNode.hasFocus) {
      final formatted = _formatForInput(widget.contextData.fieldState.value);
      if (formatted != _textController.text) {
        _textController.value = TextEditingValue(
          text: formatted,
          selection: TextSelection.collapsed(offset: formatted.length),
        );
      }
    }
  }

  void _handleFocusChange() {
    if (!_effectiveFocusNode.hasFocus) {
      final formatted = _formatForInput(widget.contextData.fieldState.value);
      if (formatted != _textController.text && mounted) {
        _textController.text = formatted;
      }
    }
  }

  @override
  void dispose() {
    _effectiveFocusNode.removeListener(_handleFocusChange);
    _ownedFocusNode?.dispose();
    _textController.dispose();
    super.dispose();
  }

  FormioCurrencyPreset? get _currencyPreset {
    final comp = widget.contextData.component;
    if (comp.type != 'currency') return null;
    return FormioCurrencyPreset.fromCode(
      comp.currencyCode,
      overrideDecimalDigits: comp.decimalLimit,
    );
  }

  String _formatForInput(Object? raw) {
    if (raw == null || raw.toString().trim().isEmpty) return '';
    final decimal = FormioDecimal.tryParse(raw);
    if (decimal == null) return raw.toString();
    final preset = _currencyPreset;
    if (preset != null) {
      return decimal.format(
        decimalDigits: preset.decimalDigits,
        roundingMode: preset.roundingMode,
      );
    }
    if (widget.contextData.component.decimalLimit != null) {
      return decimal.format(
        decimalDigits: widget.contextData.component.decimalLimit,
      );
    }
    return decimal.format();
  }

  @override
  Widget build(BuildContext context) {
    final ctx = widget.contextData;
    final comp = ctx.component;
    final isReadOnly = ctx.isReadOnly;
    final preset = _currencyPreset;
    final allowDecimals = (preset?.decimalDigits ?? comp.decimalLimit ?? 2) > 0;
    final ambientDirection = Directionality.of(context);

    final effectivePrefix = comp.prefix.isNotEmpty
        ? comp.prefix
        : (preset != null && !preset.symbolAsSuffix ? preset.symbol : '');
    final effectiveSuffix = comp.suffix.isNotEmpty
        ? comp.suffix
        : (preset != null && preset.symbolAsSuffix ? preset.symbol : '');

    final forceLtrBox =
        _hasLatinAffix(effectivePrefix) || _hasLatinAffix(effectiveSuffix);

    final inputWidget = Directionality(
      textDirection: forceLtrBox ? TextDirection.ltr : ambientDirection,
      child: TextField(
        controller: _textController,
        focusNode: _effectiveFocusNode,
        readOnly: isReadOnly,
        canRequestFocus: !isReadOnly,
        enableInteractiveSelection: !isReadOnly,
        showCursor: !isReadOnly,
        style: ctx.theme.effectiveInputTextStyle(
          context,
          isReadOnly: isReadOnly,
        ),
        textDirection: TextDirection.ltr,
        textAlign: forceLtrBox
            ? TextAlign.start
            : (ambientDirection == TextDirection.rtl
                  ? TextAlign.right
                  : TextAlign.left),
        keyboardType: TextInputType.numberWithOptions(
          decimal: allowDecimals,
          signed: true,
        ),
        textInputAction: TextInputAction.next,
        onTapOutside: (_) => _effectiveFocusNode.unfocus(),
        inputFormatters: <TextInputFormatter>[
          const WesternDigitsInputFormatter(),
          FilteringTextInputFormatter.allow(
            RegExp(allowDecimals ? r'[-0-9.]' : r'[-0-9]'),
          ),
        ],
        decoration: ctx.theme.buildInputDecoration(
          context,
          hintText: comp.placeholder,
          prefixText: effectivePrefix,
          prefixIconName: comp.prefixIconName,
          suffixText: effectiveSuffix,
          suffixIconName: comp.suffixIconName,
          hasError: ctx.fieldState.errorText != null,
          enabled: !isReadOnly,
        ),
        onChanged: (rawText) {
          final trimmed = rawText.trim();
          if (trimmed.isEmpty || trimmed == '-') {
            ctx.onChanged(null);
            return;
          }
          final parsed = FormioDecimal.tryParse(trimmed);
          if (parsed == null) {
            ctx.onChanged(trimmed);
            return;
          }
          if (preset != null) {
            final quantized = parsed.round(
              decimalDigits: preset.decimalDigits,
              roundingMode: preset.roundingMode,
            );
            ctx.onChanged(
              quantized.format(
                decimalDigits: preset.decimalDigits,
                roundingMode: preset.roundingMode,
              ),
            );
          } else if (parsed.scale == 0) {
            ctx.onChanged(parsed.toJsonValue());
          } else {
            ctx.onChanged(parsed.format());
          }
        },
      ),
    );

    if (widget.suppressChrome) {
      return inputWidget;
    }

    return FormioFieldChrome(
      component: comp,
      errorText: ctx.fieldState.errorText,
      isRequiredOverride: ctx.fieldState.isRequired,
      child: inputWidget,
    );
  }

  static final RegExp _latinOnly = RegExp(r'^[\x00-\x7F]+$');

  static bool _hasLatinAffix(String affix) =>
      affix.isNotEmpty && _latinOnly.hasMatch(affix);
}
