import 'package:material_ui/material_ui.dart';

import '../models/formio_component_schema.dart';
import '../registry/formio_component_build_context.dart';

/// Built-in renderer for structural Form.io containers and actions: `panel`,
/// `fieldset`, `well`, responsive 12-unit `columns`, `tabs`, `table`,
/// `container`, `htmlelement`/`content`, and `button`.
class FormioLayoutComponent extends StatefulWidget {
  /// Creates a layout or action Form.io component.
  const FormioLayoutComponent({required this.contextData, super.key});

  /// Component build context supplying schema, state, theme, and child builder.
  final FormioComponentBuildContext contextData;

  @override
  State<FormioLayoutComponent> createState() => _FormioLayoutComponentState();
}

class _FormioLayoutComponentState extends State<FormioLayoutComponent> {
  int _selectedTabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final comp = widget.contextData.component;
    return switch (comp.type) {
      'panel' || 'fieldset' || 'well' => _buildSectionCard(context, comp),
      'columns' => _buildResponsiveColumns(context, comp),
      'tabs' => _buildTabs(context, comp),
      'table' => _buildTable(context, comp),
      'htmlelement' || 'content' => _buildRichContent(context, comp),
      'button' => _buildActionButton(context, comp),
      _ => _buildVerticalChildren(comp.components),
    };
  }

  Widget _buildVerticalChildren(List<FormioComponentSchema> children) {
    if (children.isEmpty) return const SizedBox.shrink();
    final spacing = widget.contextData.theme.fieldSpacing;
    final built = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (children[i].hidden || children[i].type == 'hidden') continue;
      if (built.isNotEmpty) {
        built.add(SizedBox(height: spacing));
      }
      built.add(widget.contextData.buildChild(children[i]));
    }
    if (built.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: built,
    );
  }

  Widget _buildSectionCard(BuildContext context, FormioComponentSchema comp) {
    final theme = widget.contextData.theme;
    final scheme = Theme.of(context).colorScheme;
    final isWell = comp.type == 'well';
    final hasTitle = !comp.hideLabel && comp.label.trim().isNotEmpty;

    return Container(
      padding: theme.panelPadding,
      decoration: BoxDecoration(
        color: isWell
            ? scheme.surfaceContainerHighest.withValues(alpha: 0.35)
            : (theme.surfaceColor ?? scheme.surface),
        borderRadius: BorderRadius.circular(theme.panelBorderRadius),
        border: Border.all(color: theme.borderColor ?? scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (hasTitle) ...<Widget>[
            Text(
              comp.label,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            Divider(
              height: 1,
              color: (theme.borderColor ?? scheme.outlineVariant).withValues(
                alpha: 0.7,
              ),
            ),
            const SizedBox(height: 14),
          ],
          _buildVerticalChildren(comp.components),
        ],
      ),
    );
  }

  Widget _buildResponsiveColumns(
    BuildContext context,
    FormioComponentSchema comp,
  ) {
    if (comp.columns.isEmpty) return const SizedBox.shrink();
    final theme = widget.contextData.theme;

    return LayoutBuilder(
      builder: (boxContext, constraints) {
        final isCompact = constraints.maxWidth < 560;
        if (isCompact) {
          final stacked = <Widget>[];
          for (final col in comp.columns) {
            if (col.components.isEmpty) continue;
            if (stacked.isNotEmpty) {
              stacked.add(SizedBox(height: theme.fieldSpacing));
            }
            stacked.add(_buildVerticalChildren(col.components));
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: stacked,
          );
        }

        final rowChildren = <Widget>[];
        for (var i = 0; i < comp.columns.length; i++) {
          final col = comp.columns[i];
          if (col.offset > 0) {
            rowChildren.add(Spacer(flex: col.offset));
          }
          rowChildren.add(
            Expanded(
              flex: col.width,
              child: _buildVerticalChildren(col.components),
            ),
          );
          if (i < comp.columns.length - 1) {
            rowChildren.add(SizedBox(width: theme.columnGap));
          }
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: rowChildren,
        );
      },
    );
  }

  Widget _buildTabs(BuildContext context, FormioComponentSchema comp) {
    if (comp.components.isEmpty) return const SizedBox.shrink();
    final safeIndex = _selectedTabIndex.clamp(0, comp.components.length - 1);
    final scheme = Theme.of(context).colorScheme;
    final theme = widget.contextData.theme;

    return Container(
      decoration: BoxDecoration(
        color: theme.surfaceColor ?? scheme.surface,
        borderRadius: BorderRadius.circular(theme.panelBorderRadius),
        border: Border.all(color: theme.borderColor ?? scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 12, 6),
            child: Row(
              children: List<Widget>.generate(comp.components.length, (index) {
                final tabPanel = comp.components[index];
                final active = index == safeIndex;
                return Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: ChoiceChip(
                    label: Text(tabPanel.label),
                    selected: active,
                    onSelected: (_) =>
                        setState(() => _selectedTabIndex = index),
                  ),
                );
              }),
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: theme.panelPadding,
            child: _buildVerticalChildren(
              comp.components[safeIndex].components,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTable(BuildContext context, FormioComponentSchema comp) {
    if (comp.tableRows.isEmpty) return const SizedBox.shrink();
    final theme = widget.contextData.theme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: comp.tableRows
          .map((row) {
            return Padding(
              padding: EdgeInsetsDirectional.only(bottom: theme.fieldSpacing),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  for (var c = 0; c < row.length; c++) ...<Widget>[
                    Expanded(child: _buildVerticalChildren(row[c])),
                    if (c < row.length - 1) SizedBox(width: theme.columnGap),
                  ],
                ],
              ),
            );
          })
          .toList(growable: false),
    );
  }

  Widget _buildRichContent(BuildContext context, FormioComponentSchema comp) {
    final raw = comp.htmlContent.trim();
    if (raw.isEmpty) return const SizedBox.shrink();
    final plain = _stripHtmlToReadableText(raw);
    if (plain.isEmpty) return const SizedBox.shrink();

    final isHeading = RegExp(r'^<h[1-3]\b', caseSensitive: false).hasMatch(raw);
    final textTheme = Theme.of(context).textTheme;

    return Text(
      plain,
      style: isHeading
          ? textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)
          : textTheme.bodyMedium,
    );
  }

  Widget _buildActionButton(BuildContext context, FormioComponentSchema comp) {
    final ctx = widget.contextData;
    if (ctx.controller.readOnly && comp.action == 'submit') {
      return const SizedBox.shrink();
    }

    final label = comp.label.trim().isNotEmpty
        ? comp.label
        : (comp.action == 'reset'
              ? ctx.localizations.resetLabel
              : ctx.localizations.submitLabel);

    void handleTap() {
      switch (comp.action) {
        case 'reset':
          if (ctx.onResetRequested != null) {
            ctx.onResetRequested!();
          } else {
            ctx.controller.reset();
          }
        case 'event':
          if (comp.eventName != null) {
            ctx.controller.emitCustomEvent(comp.eventName!);
          }
        default:
          ctx.onSubmitRequested?.call();
      }
    }

    if (comp.action == 'reset') {
      return OutlinedButton(
        onPressed: ctx.isReadOnly ? null : handleTap,
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: 20,
            vertical: 14,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(ctx.theme.inputBorderRadius),
          ),
        ),
        child: Text(label),
      );
    }

    return FilledButton(
      onPressed: ctx.isReadOnly ? null : handleTap,
      style: FilledButton.styleFrom(
        backgroundColor: ctx.theme.primaryColor,
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: 22,
          vertical: 14,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ctx.theme.inputBorderRadius),
        ),
      ),
      child: Text(label),
    );
  }

  static String _stripHtmlToReadableText(String html) {
    return html
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'</p\s*>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'</li\s*>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'<li\b[^>]*>', caseSensitive: false), '• ')
        .replaceAll(RegExp(r'<[^>]*>'), '')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .trim();
  }
}
