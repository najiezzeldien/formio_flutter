import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/western_digits_input_formatter.dart';
import '../registry/formio_component_build_context.dart';
import 'formio_field_chrome.dart';

/// Built-in renderer for Form.io `textfield`, `textarea`, `email`, `url`,
/// `password`, `phoneNumber`, and `tags` components.
///
/// Synchronizes external value calculations without jumping the user's cursor
/// and disposes its internal [TextEditingController] deterministically.
class FormioTextComponent extends StatefulWidget {
  /// Creates a text-based Form.io input component.
  const FormioTextComponent({
    required this.contextData,
    this.focusNode,
    this.suppressChrome = false,
    super.key,
  });

  /// Component build context supplying schema, state, theme, and callbacks.
  final FormioComponentBuildContext contextData;

  /// Optional external focus node managed by `FormioController`.
  final FocusNode? focusNode;

  /// Whether to render only the bare input field without [FormioFieldChrome]
  /// (used inside compact `datagrid` table cells whose header already displays
  /// the column title).
  final bool suppressChrome;

  @override
  State<FormioTextComponent> createState() => _FormioTextComponentState();
}

class _FormioTextComponentState extends State<FormioTextComponent> {
  late final TextEditingController _textController;
  FocusNode? _ownedFocusNode;
  bool _obscurePassword = true;

  FocusNode get _effectiveFocusNode =>
      widget.focusNode ?? (_ownedFocusNode ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(
      text: _serializeValue(widget.contextData.fieldState.value),
    );
  }

  @override
  void didUpdateWidget(covariant FormioTextComponent oldWidget) {
    super.didUpdateWidget(oldWidget);
    final incoming = _serializeValue(widget.contextData.fieldState.value);
    if (incoming != _textController.text) {
      if (!_effectiveFocusNode.hasFocus) {
        _textController.value = TextEditingValue(
          text: incoming,
          selection: TextSelection.collapsed(offset: incoming.length),
        );
      }
    }
  }

  @override
  void dispose() {
    _ownedFocusNode?.dispose();
    _textController.dispose();
    super.dispose();
  }

  String _serializeValue(Object? raw) {
    if (raw == null) return '';
    if (raw is List) {
      return raw
          .map((e) => e?.toString() ?? '')
          .where((s) => s.isNotEmpty)
          .join(', ');
    }
    return raw.toString();
  }

  @override
  Widget build(BuildContext context) {
    final ctx = widget.contextData;
    final comp = ctx.component;
    final isReadOnly = ctx.isReadOnly;
    final isPassword = comp.type == 'password';
    final isMultiline = comp.type == 'textarea';
    final hasError = ctx.fieldState.errorText != null;

    final keyboardType = switch (comp.type) {
      'email' => TextInputType.emailAddress,
      'url' => TextInputType.url,
      'phoneNumber' => TextInputType.phone,
      'textarea' => TextInputType.multiline,
      _ => TextInputType.text,
    };
    final autofillHints = switch (comp.type) {
      'email' => const <String>[AutofillHints.email],
      'url' => const <String>[AutofillHints.url],
      'phoneNumber' => const <String>[AutofillHints.telephoneNumber],
      'password' => const <String>[AutofillHints.password],
      _ => null,
    };
    final isMachineValue =
        comp.type == 'email' ||
        comp.type == 'url' ||
        comp.type == 'password' ||
        comp.type == 'phoneNumber';

    final formatters = <TextInputFormatter>[
      if (ctx.theme.normalizeDigitsToWestern)
        const WesternDigitsInputFormatter(),
      if (comp.validation.maxLength != null)
        LengthLimitingTextInputFormatter(comp.validation.maxLength),
    ];

    final inputWidget = Directionality(
      textDirection:
          comp.type == 'phoneNumber' ||
              (isMachineValue &&
                  (_hasLatinAffix(comp.prefix) || _hasLatinAffix(comp.suffix)))
          ? TextDirection.ltr
          : Directionality.of(context),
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
        textDirection: isMachineValue ? TextDirection.ltr : null,
        obscureText: isPassword && _obscurePassword,
        keyboardType: keyboardType,
        autofillHints: isReadOnly ? null : autofillHints,
        autocorrect: !isMachineValue,
        enableSuggestions: !isMachineValue,
        onTapOutside: (_) => _effectiveFocusNode.unfocus(),
        textInputAction: isMultiline
            ? TextInputAction.newline
            : TextInputAction.next,
        minLines: isMultiline ? comp.rowsCount : 1,
        maxLines: isMultiline
            ? comp.rowsCount + 4
            : (isReadOnly && !isPassword ? 3 : 1),
        inputFormatters: formatters,
        decoration: ctx.theme.buildInputDecoration(
          context,
          hintText: comp.placeholder,
          prefixText: comp.prefix,
          prefixIconName: comp.prefixIconName,
          suffixText: comp.suffix,
          suffixIconName: comp.suffixIconName,
          hasError: hasError,
          enabled: !isReadOnly,
          suffixIcon: isPassword
              ? IconButton(
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 20,
                  ),
                )
              : null,
        ),
        onChanged: (text) {
          if (comp.type == 'tags' && comp.multiple) {
            final items = text
                .split(',')
                .map((e) => e.trim())
                .where((e) => e.isNotEmpty)
                .toList(growable: false);
            ctx.onChanged(items);
          } else {
            ctx.onChanged(text);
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
