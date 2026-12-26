import 'package:material_ui/material_ui.dart';

import '../controller/formio_field_state.dart';
import '../models/formio_component_schema.dart';
import '../registry/formio_component_build_context.dart';
import '../theme/formio_theme.dart';

/// Built-in renderer for structural Form.io containers and actions: `panel`,
/// `fieldset`, `well`, responsive 12-unit `columns`, `tabs`, `table`,
/// `container`, `htmlelement`/`content`, and `button`.
class FormioLayoutComponent extends StatelessWidget {
  /// Creates a layout or action Form.io component.
  const FormioLayoutComponent({required this.contextData, super.key});

  /// Component build context supplying schema, state, theme, and child builder.
  final FormioComponentBuildContext contextData;

  @override
  Widget build(BuildContext context) {
    final comp = contextData.component;
    return switch (comp.type) {
      'panel' ||
      'fieldset' ||
      'well' => _FormioSectionCard(contextData: contextData),
      'columns' => _FormioResponsiveColumns(contextData: contextData),
      'tabs' => _FormioTabsContainer(contextData: contextData),
      'table' => _FormioResponsiveTable(contextData: contextData),
      'htmlelement' ||
      'content' => _FormioRichTextContent(contextData: contextData),
      'button' => _FormioActionButton(contextData: contextData),
      _ => _FormioVerticalChildren(
        contextData: contextData,
        items: comp.components,
      ),
    };
  }
}

/// Reusable primary action button supporting both Material 3 `FilledButton` and
/// custom `FormioThemeData.primaryButtonGradient` decorations.
class FormioPrimaryActionButton extends StatelessWidget {
  /// Creates a themed primary Form.io action button.
  const FormioPrimaryActionButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.expandWidth = false,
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

  @override
  Widget build(BuildContext context) {
    final theme = FormioTheme.of(context);
    final radius = BorderRadius.circular(theme.inputBorderRadius);
    final foreground = theme.resolveOnPrimaryColor(context);
    final textStyle = theme.effectiveButtonTextStyle(
      context,
      foregroundColor: foreground,
    );

    if (theme.primaryButtonGradient != null) {
      return Opacity(
        opacity: onPressed == null ? 0.5 : 1.0,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: theme.primaryButtonGradient,
            borderRadius: radius,
            boxShadow: onPressed == null ? null : theme.primaryButtonBoxShadow,
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: radius,
              onTap: onPressed,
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
                    if (icon != null) ...<Widget>[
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

    if (icon != null) {
      return FilledButton.icon(
        onPressed: onPressed,
        style: buttonStyle,
        icon: Icon(icon, size: 18),
        label: Text(label),
      );
    }

    return FilledButton(
      onPressed: onPressed,
      style: buttonStyle,
      child: Text(label),
    );
  }
}

class _FormioSectionCard extends StatelessWidget {
  const _FormioSectionCard({required this.contextData});

  final FormioComponentBuildContext contextData;

  @override
  Widget build(BuildContext context) {
    final comp = contextData.component;
    final visibleChildren = comp.components
        .where((c) => !c.isPermanentlyHidden)
        .toList(growable: false);
    if (comp.components.isNotEmpty && visibleChildren.isEmpty) {
      return const SizedBox.shrink();
    }

    final theme = contextData.theme;
    final scheme = Theme.of(context).colorScheme;
    final isWell = comp.type == 'well';
    final cleanLabel = comp.label.trim();
    final hasTitle = !comp.hideLabel && cleanLabel.isNotEmpty;
    final borderColor = theme.resolveBorderColor(context);
    final surfaceColor = theme.resolveSurfaceColor(context);

    if (!isWell && theme.hasStyledPanelHeader) {
      final headerDividerColor = theme.panelHeaderBorderColor ?? borderColor;
      final accent = theme.panelHeaderAccentBorder;
      final headerBorder = BorderDirectional(
        top: accent?.top ?? BorderSide.none,
        start: accent?.start ?? BorderSide.none,
        end: accent?.end ?? BorderSide.none,
        bottom: accent != null && accent.bottom != BorderSide.none
            ? accent.bottom
            : BorderSide(color: headerDividerColor),
      );

      return Container(
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: BorderRadius.circular(theme.panelBorderRadius),
          border: Border.all(color: borderColor),
          boxShadow: theme.panelBoxShadow,
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (hasTitle)
              Container(
                padding: theme.panelHeaderPadding,
                decoration: BoxDecoration(
                  color: theme.panelHeaderGradient == null
                      ? theme.panelHeaderBackgroundColor
                      : null,
                  gradient: theme.panelHeaderGradient,
                  border: headerBorder,
                ),
                child: Text(
                  cleanLabel,
                  style: theme.effectivePanelTitleTextStyle(context),
                ),
              ),
            Padding(
              padding: theme.panelPadding,
              child: _FormioVerticalChildren(
                contextData: contextData,
                items: visibleChildren,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: theme.panelPadding,
      decoration: BoxDecoration(
        color: isWell
            ? scheme.surfaceContainerHighest.withValues(alpha: 0.35)
            : surfaceColor,
        borderRadius: BorderRadius.circular(theme.panelBorderRadius),
        border: Border.all(color: borderColor),
        boxShadow: isWell ? null : theme.panelBoxShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (hasTitle) ...<Widget>[
            Text(
              cleanLabel,
              style: theme.effectivePanelTitleTextStyle(context),
            ),
            const SizedBox(height: 12),
            Divider(
              height: 1,
              color: (theme.panelHeaderBorderColor ?? borderColor).withValues(
                alpha: 0.75,
              ),
            ),
            const SizedBox(height: 14),
          ],
          _FormioVerticalChildren(
            contextData: contextData,
            items: visibleChildren,
          ),
        ],
      ),
    );
  }
}

class _FormioResponsiveColumns extends StatelessWidget {
  const _FormioResponsiveColumns({required this.contextData});

  final FormioComponentBuildContext contextData;

  @override
  Widget build(BuildContext context) {
    final comp = contextData.component;
    if (comp.columns.isEmpty) return const SizedBox.shrink();
    final theme = contextData.theme;

    return LayoutBuilder(
      builder: (boxContext, constraints) {
        final isCompact = constraints.maxWidth <= theme.compactBreakpoint;
        if (isCompact) {
          final nonEmptyCols = comp.columns
              .where((col) => col.components.any((c) => !c.isPermanentlyHidden))
              .toList(growable: false);
          if (nonEmptyCols.isEmpty) return const SizedBox.shrink();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              for (var i = 0; i < nonEmptyCols.length; i++) ...<Widget>[
                if (i > 0) SizedBox(height: theme.fieldSpacing),
                _FormioVerticalChildren(
                  contextData: contextData,
                  items: nonEmptyCols[i].components,
                ),
              ],
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            for (var i = 0; i < comp.columns.length; i++) ...<Widget>[
              if (comp.columns[i].offset > 0)
                Spacer(flex: comp.columns[i].offset),
              Expanded(
                flex: comp.columns[i].width,
                child: _FormioVerticalChildren(
                  contextData: contextData,
                  items: comp.columns[i].components,
                ),
              ),
              if (i < comp.columns.length - 1) SizedBox(width: theme.columnGap),
            ],
          ],
        );
      },
    );
  }
}

class _FormioTabsContainer extends StatefulWidget {
  const _FormioTabsContainer({required this.contextData});

  final FormioComponentBuildContext contextData;

  @override
  State<_FormioTabsContainer> createState() => _FormioTabsContainerState();
}

class _FormioTabsContainerState extends State<_FormioTabsContainer> {
  int _selectedTabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final comp = widget.contextData.component;
    if (comp.components.isEmpty) return const SizedBox.shrink();
    final safeIndex = _selectedTabIndex.clamp(0, comp.components.length - 1);
    final theme = widget.contextData.theme;
    final borderColor = theme.resolveBorderColor(context);

    return Container(
      decoration: BoxDecoration(
        color: theme.resolveSurfaceColor(context),
        borderRadius: BorderRadius.circular(theme.panelBorderRadius),
        border: Border.all(color: borderColor),
        boxShadow: theme.panelBoxShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 12, 6),
            child: Wrap(
              runSpacing: 8,
              children: <Widget>[
                for (var i = 0; i < comp.components.length; i++)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      label: Text(
                        comp.components[i].label,
                        style: theme.effectiveOptionTextStyle(
                          context,
                          isSelected: i == safeIndex,
                        ),
                      ),
                      selected: i == safeIndex,
                      onSelected: (_) => setState(() => _selectedTabIndex = i),
                    ),
                  ),
              ],
            ),
          ),
          Divider(height: 1, color: borderColor),
          Padding(
            padding: theme.panelPadding,
            child: _FormioVerticalChildren(
              contextData: widget.contextData,
              items: comp.components[safeIndex].components,
            ),
          ),
        ],
      ),
    );
  }
}

class _FormioResponsiveTable extends StatelessWidget {
  const _FormioResponsiveTable({required this.contextData});

  final FormioComponentBuildContext contextData;

  @override
  Widget build(BuildContext context) {
    final rows = contextData.component.tableRows;
    if (rows.isEmpty) return const SizedBox.shrink();
    final theme = contextData.theme;

    return LayoutBuilder(
      builder: (boxContext, constraints) {
        final isCompact = constraints.maxWidth <= theme.compactBreakpoint;
        final activeRows = <List<List<FormioComponentSchema>>>[];
        for (final row in rows) {
          final nonEmptyCells = row
              .where((cell) => cell.any((c) => !c.isPermanentlyHidden))
              .toList(growable: false);
          if (nonEmptyCells.isNotEmpty) {
            activeRows.add(nonEmptyCells);
          }
        }
        if (activeRows.isEmpty) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            for (var r = 0; r < activeRows.length; r++) ...<Widget>[
              if (r > 0) SizedBox(height: theme.fieldSpacing),
              if (isCompact || activeRows[r].length == 1)
                _FormioStackedTableRow(
                  contextData: contextData,
                  cells: activeRows[r],
                )
              else
                _FormioHorizontalTableRow(
                  contextData: contextData,
                  cells: activeRows[r],
                ),
            ],
          ],
        );
      },
    );
  }
}

class _FormioStackedTableRow extends StatelessWidget {
  const _FormioStackedTableRow({
    required this.contextData,
    required this.cells,
  });

  final FormioComponentBuildContext contextData;
  final List<List<FormioComponentSchema>> cells;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (var i = 0; i < cells.length; i++) ...<Widget>[
          if (i > 0) SizedBox(height: contextData.theme.fieldSpacing),
          _FormioVerticalChildren(contextData: contextData, items: cells[i]),
        ],
      ],
    );
  }
}

class _FormioHorizontalTableRow extends StatelessWidget {
  const _FormioHorizontalTableRow({
    required this.contextData,
    required this.cells,
  });

  final FormioComponentBuildContext contextData;
  final List<List<FormioComponentSchema>> cells;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (var c = 0; c < cells.length; c++) ...<Widget>[
          Expanded(
            child: _FormioVerticalChildren(
              contextData: contextData,
              items: cells[c],
            ),
          ),
          if (c < cells.length - 1)
            SizedBox(width: contextData.theme.columnGap),
        ],
      ],
    );
  }
}

class _FormioRichTextContent extends StatelessWidget {
  const _FormioRichTextContent({required this.contextData});

  final FormioComponentBuildContext contextData;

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

  @override
  Widget build(BuildContext context) {
    final raw = contextData.component.htmlContent.trim();
    if (raw.isEmpty) return const SizedBox.shrink();
    final plain = _stripHtmlToReadableText(raw);
    if (plain.isEmpty) return const SizedBox.shrink();

    final isHeading = RegExp(r'^<h[1-3]\b', caseSensitive: false).hasMatch(raw);
    final theme = contextData.theme;
    final textTheme = Theme.of(context).textTheme;
    final baseStyle = isHeading
        ? textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)
        : textTheme.bodyMedium;

    return Text(
      plain,
      style: theme.applyFont(baseStyle, overrideExistingFamily: true),
    );
  }
}

class _FormioActionButton extends StatelessWidget {
  const _FormioActionButton({required this.contextData});

  final FormioComponentBuildContext contextData;

  void _handleTap() {
    final comp = contextData.component;
    switch (comp.action) {
      case 'reset':
        if (contextData.onResetRequested != null) {
          contextData.onResetRequested!();
        } else {
          contextData.controller.reset();
        }
      case 'event':
        if (comp.eventName != null) {
          contextData.controller.emitCustomEvent(comp.eventName!);
        }
      default:
        contextData.onSubmitRequested?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final comp = contextData.component;
    final theme = contextData.theme;
    if (comp.action == 'submit' &&
        (contextData.controller.readOnly ||
            (theme.suppressSubmitButton &&
                !contextData.controller.schema.isWizard))) {
      return const SizedBox.shrink();
    }

    final label = comp.label.trim().isNotEmpty
        ? comp.label
        : (comp.action == 'reset'
              ? contextData.localizations.resetLabel
              : contextData.localizations.submitLabel);

    if (comp.action == 'reset') {
      return OutlinedButton(
        onPressed: contextData.isReadOnly ? null : _handleTap,
        style: OutlinedButton.styleFrom(
          foregroundColor: theme.resolvePrimaryColor(context),
          side: BorderSide(color: theme.resolveBorderColor(context)),
          textStyle: theme.effectiveButtonTextStyle(context),
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: 20,
            vertical: 14,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(theme.inputBorderRadius),
          ),
        ),
        child: Text(label),
      );
    }

    return FormioPrimaryActionButton(
      label: label,
      onPressed: contextData.isReadOnly ? null : _handleTap,
    );
  }
}

class _FormioVerticalChildren extends StatelessWidget {
  const _FormioVerticalChildren({
    required this.contextData,
    required this.items,
  });

  final FormioComponentBuildContext contextData;
  final List<FormioComponentSchema> items;

  @override
  Widget build(BuildContext context) {
    final visible = items
        .where((c) => !c.isPermanentlyHidden)
        .toList(growable: false);
    if (visible.isEmpty) return const SizedBox.shrink();

    final spacing = contextData.theme.fieldSpacing;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (var i = 0; i < visible.length; i++)
          _FormioSpacedChild(
            contextData: contextData,
            component: visible[i],
            topSpacing: i == 0 ? 0 : spacing,
          ),
      ],
    );
  }
}

class _FormioSpacedChild extends StatelessWidget {
  const _FormioSpacedChild({
    required this.contextData,
    required this.component,
    required this.topSpacing,
  });

  final FormioComponentBuildContext contextData;
  final FormioComponentSchema component;
  final double topSpacing;

  @override
  Widget build(BuildContext context) {
    final built = contextData.buildChild(component);
    if (topSpacing <= 0) return built;
    final hasDynamicVisibility =
        component.conditional.hasCondition ||
        component.logicRules.isNotEmpty ||
        component.hidden;
    if (!hasDynamicVisibility) {
      return Padding(
        padding: EdgeInsetsDirectional.only(top: topSpacing),
        child: built,
      );
    }

    return ValueListenableBuilder<FormioFieldState>(
      valueListenable: contextData.controller.nodeListenable(component),
      builder: (_, state, childWidget) {
        if (!state.isVisible) return const SizedBox.shrink();
        return Padding(
          padding: EdgeInsetsDirectional.only(top: topSpacing),
          child: childWidget,
        );
      },
      child: built,
    );
  }
}
