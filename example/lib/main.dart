import 'dart:convert';

import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:formio_kit/formio_kit.dart';
import 'package:material_ui/material_ui.dart';

import 'demo_adapters.dart';
import 'demo_schemas.dart';
import 'l10n/generated/app_localizations.dart';
import 'star_rating_field.dart';

void main() {
  runApp(const FormioShowcaseApp());
}

/// Root interactive studio demonstrating `formio_kit` capabilities across
/// Arabic (`RTL`) and English (`LTR`), Light/Dark themes, Material/Cupertino
/// adaptation, universal `FormioThemeData` presentation modes, virtualized
/// slivers, multi-step wizards, custom component registries, read-only form
/// hydration, and zero-latency submission viewing.
class FormioShowcaseApp extends StatefulWidget {
  /// Creates the `formio_kit` showcase studio application.
  const FormioShowcaseApp({super.key});

  @override
  State<FormioShowcaseApp> createState() => _FormioShowcaseAppState();
}

class _FormioShowcaseAppState extends State<FormioShowcaseApp> {
  Locale _locale = const Locale('en');
  ThemeMode _themeMode = ThemeMode.light;
  FormioVisualStyle _visualStyle = FormioVisualStyle.adaptive;

  void _toggleLocale() {
    setState(() {
      _locale = _locale.languageCode == 'ar'
          ? const Locale('en')
          : const Locale('ar');
    });
  }

  void _toggleThemeMode() {
    setState(() {
      _themeMode = _themeMode == ThemeMode.light
          ? ThemeMode.dark
          : ThemeMode.light;
    });
  }

  void _toggleVisualStyle() {
    setState(() {
      _visualStyle = _visualStyle == FormioVisualStyle.adaptive
          ? FormioVisualStyle.cupertino
          : FormioVisualStyle.adaptive;
    });
  }

  @override
  Widget build(BuildContext context) {
    const seedColor = Color(0xFF0F766E);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: _locale,
      themeMode: _themeMode,
      supportedLocales: ExampleLocalizations.supportedLocales,
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        ExampleLocalizations.delegate,
        FormioLocalizationsDelegate.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: seedColor,
        brightness: Brightness.light,
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: seedColor,
        brightness: Brightness.dark,
      ),
      home: _StudioHomeScreen(
        locale: _locale,
        themeMode: _themeMode,
        visualStyle: _visualStyle,
        onToggleLocale: _toggleLocale,
        onToggleThemeMode: _toggleThemeMode,
        onToggleVisualStyle: _toggleVisualStyle,
      ),
    );
  }
}

class _StudioHomeScreen extends StatefulWidget {
  const _StudioHomeScreen({
    required this.locale,
    required this.themeMode,
    required this.visualStyle,
    required this.onToggleLocale,
    required this.onToggleThemeMode,
    required this.onToggleVisualStyle,
  });

  final Locale locale;
  final ThemeMode themeMode;
  final FormioVisualStyle visualStyle;
  final VoidCallback onToggleLocale;
  final VoidCallback onToggleThemeMode;
  final VoidCallback onToggleVisualStyle;

  @override
  State<_StudioHomeScreen> createState() => _StudioHomeScreenState();
}

class _StudioHomeScreenState extends State<_StudioHomeScreen> {
  final ValueNotifier<int> _tabIndex = ValueNotifier<int>(0);
  final Set<int> _visitedTabs = <int>{0};
  bool _enterpriseReadOnly = false;
  bool _viewerUsesSchema = true;
  FormioDecimalSerialization _decimalMode =
      FormioDecimalSerialization.exactString;
  bool _useFormioServerEnvelope = false;
  bool _includeNulls = false;
  FormioSelectPresentation _customSelectMode =
      FormioSelectPresentation.anchored;
  FormioDataGridPresentation _customGridMode =
      FormioDataGridPresentation.adaptive;
  FormioFilePresentation _customFileMode = FormioFilePresentation.dropzone;
  bool _useGradientPreset = false;

  late final FormioController _enterpriseController;
  late final TextEditingController _liveJsonController;
  late final DemoEnvironmentAdapters _adapters;
  final ValueNotifier<int?> _draftFieldCount = ValueNotifier<int?>(null);
  FormioSchema? _customPlaygroundSchema;
  Map<String, Object?> _lastSubmittedPayload = DemoSchemas.sampleSubmissionData;

  @override
  void initState() {
    super.initState();
    _adapters = DemoEnvironmentAdapters(
      resolveLanguageCode: () => widget.locale.languageCode,
      onPreviewFile: _showFilePreview,
    );
    _enterpriseController = FormioController(
      schema: DemoSchemas.enterpriseSchema(widget.locale.languageCode),
      timezone: FormioTimezone.asiaRiyadh,
      networkAdapter: _adapters,
      decimalSerialization: _decimalMode,
      onDraftChanged: (draft) => _draftFieldCount.value = draft.length,
    );
    const initialPlaygroundMap = <String, Object?>{
      'display': 'form',
      'components': <Map<String, Object?>>[
        <String, Object?>{
          'type': 'textfield',
          'key': 'projectCode',
          'label': 'Project Code',
          'defaultValue': 'PRJ-2026',
          'validate': <String, Object?>{'required': true},
        },
        <String, Object?>{
          'type': 'datetime',
          'key': 'startDate',
          'label': 'Start Date',
          'defaultValue': '2026-05-10',
        },
        <String, Object?>{
          'type': 'datetime',
          'key': 'endDate',
          'label': 'End Date',
          'defaultValue': '2026-05-14',
        },
        <String, Object?>{
          'type': 'number',
          'key': 'durationDays',
          'label': 'Duration (moment.diff Days)',
          'decimalLimit': 0,
          'disabled': true,
          'calculateValue': "value = moment(data.endDate).isValid() && moment(data.startDate).isValid() ? Math.max(0, moment(data.endDate).diff(moment(data.startDate), 'days') + 1) : 0;",
        },
        <String, Object?>{
          'type': 'currency',
          'key': 'budgetSar',
          'label': 'Approved Budget',
          'currency': 'SAR',
          'defaultValue': '15000.00',
        },
        <String, Object?>{
          'type': 'textfield',
          'key': 'budgetInWords',
          'label': 'Amount in Words (Tafqeet)',
          'disabled': true,
          'calculateValue': "value = tafqeet(data.budgetSar, 'SAR', 'ar');",
        },
      ],
    };
    _liveJsonController = TextEditingController(
      text: const JsonEncoder.withIndent('  ').convert(initialPlaygroundMap),
    );
    _customPlaygroundSchema = FormioSchema.fromJson(initialPlaygroundMap);
  }

  @override
  void didUpdateWidget(covariant _StudioHomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.locale.languageCode != oldWidget.locale.languageCode) {
      _enterpriseController.updateSchema(
        DemoSchemas.enterpriseSchema(widget.locale.languageCode),
      );
    }
  }

  @override
  void dispose() {
    _enterpriseController.dispose();
    _tabIndex.dispose();
    _draftFieldCount.dispose();
    _liveJsonController.dispose();
    super.dispose();
  }

  void _cycleDecimalSerialization() {
    final next = switch (_decimalMode) {
      FormioDecimalSerialization.exactString =>
        FormioDecimalSerialization.numbersOnly,
      FormioDecimalSerialization.numbersOnly =>
        FormioDecimalSerialization.jsonNumber,
      FormioDecimalSerialization.jsonNumber =>
        FormioDecimalSerialization.exactString,
    };
    setState(() {
      _decimalMode = next;
      _enterpriseController.decimalSerialization = next;
    });
  }

  void _simulateServer422() {
    final loc = ExampleLocalizations.of(context)!;
    _enterpriseController.setFieldErrors(<String, String>{
      'data.workEmail': loc.simulated422EmailError,
    });
  }

  Future<void> _handleEnterpriseSubmit(
    Map<String, Object?> validatedData,
  ) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (!mounted) return;
    final sanitizedData = _includeNulls
        ? _enterpriseController.toSubmissionMap(includeNulls: true)
        : validatedData;
    final displayPayload = _useFormioServerEnvelope
        ? _enterpriseController.toFormioSubmission(
            includeNulls: _includeNulls,
            metadata: <String, Object?>{
              'timezone': 'Asia/Riyadh',
              'locale': widget.locale.languageCode,
            },
          )
        : sanitizedData;
    _showSubmissionDialog(displayPayload, viewerData: validatedData);
  }

  Future<void> _handleAsyncFormSubmit(
    Map<String, Object?> validatedData,
  ) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (!mounted) return;
    _showSubmissionDialog(validatedData);
  }

  void _showFilePreview(FormioFileData file) {
    if (!mounted) return;
    final loc = ExampleLocalizations.of(context)!;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(loc.sampleFilePicked(file.name))));
  }

  void _showSubmissionDialog(
    Map<String, Object?> payload, {
    Map<String, Object?>? viewerData,
  }) {
    setState(() => _lastSubmittedPayload = viewerData ?? payload);
    final loc = ExampleLocalizations.of(context)!;
    final prettyJson = const JsonEncoder.withIndent('  ').convert(payload);

    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(loc.submissionDialogTitle),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520, maxHeight: 420),
          child: SingleChildScrollView(
            child: SelectableText(
              prettyJson,
              textDirection: TextDirection.ltr,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5),
            ),
          ),
        ),
        actions: <Widget>[
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(loc.closeButton),
          ),
        ],
      ),
    );
  }

  void _showValidationSnackBar(List<String> errors) {
    final loc = ExampleLocalizations.of(context)!;
    final count = WesternDigitsNormalizer.normalize(errors.length.toString());
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(loc.validationFailedToast(count)),
        ),
      );
  }

  void _selectTab(int index) {
    _visitedTabs.add(index);
    _tabIndex.value = index;
  }

  void _applyLivePlaygroundJson() {
    final loc = ExampleLocalizations.of(context)!;
    try {
      final parsed = FormioSchema.fromJsonString(_liveJsonController.text);
      setState(() => _customPlaygroundSchema = parsed);
    } on FormatException {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(loc.invalidJsonMessage)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = ExampleLocalizations.of(context)!;
    final lang = widget.locale.languageCode;
    final baseTheme = FormioThemeData.fromMaterialTheme(Theme.of(context))
        .copyWith(visualStyle: widget.visualStyle);

    final tabs = <Widget>[
      _EnterpriseStudioTab(
        loc: loc,
        isReadOnly: _enterpriseReadOnly,
        onReadOnlyChanged: (val) => setState(() => _enterpriseReadOnly = val),
        controller: _enterpriseController,
        schema: DemoSchemas.enterpriseSchema(lang),
        adapters: _adapters,
        decimalMode: _decimalMode,
        useFormioEnvelope: _useFormioServerEnvelope,
        includeNulls: _includeNulls,
        onCycleDecimalMode: _cycleDecimalSerialization,
        onToggleEnvelope: (v) => setState(() => _useFormioServerEnvelope = v),
        onToggleIncludeNulls: (v) => setState(() => _includeNulls = v),
        onSimulate422: _simulateServer422,
        onValidationFailed: _showValidationSnackBar,
        onSubmit: _handleEnterpriseSubmit,
      ),
      _WizardStudioTab(
        bannerText: loc.wizardBanner,
        schema: DemoSchemas.wizardSchema(lang),
        onValidationFailed: _showValidationSnackBar,
        onSubmit: _handleAsyncFormSubmit,
      ),
      _CustomDesignStudioTab(
        loc: loc,
        baseTheme: baseTheme,
        schema: DemoSchemas.customRegistrySchema(lang),
        adapters: _adapters,
        selectMode: _customSelectMode,
        gridMode: _customGridMode,
        fileMode: _customFileMode,
        useGradientPreset: _useGradientPreset,
        onSelectModeChanged: (m) => setState(() => _customSelectMode = m),
        onGridModeChanged: (m) => setState(() => _customGridMode = m),
        onFileModeChanged: (m) => setState(() => _customFileMode = m),
        onGradientPresetChanged: (v) => setState(() => _useGradientPreset = v),
        onValidationFailed: _showValidationSnackBar,
        onSubmit: _handleAsyncFormSubmit,
      ),
      _ViewerPlaygroundStudioTab(
        loc: loc,
        lang: lang,
        viewerUsesSchema: _viewerUsesSchema,
        onViewerModeChanged: (v) => setState(() => _viewerUsesSchema = v),
        lastSubmittedPayload: _lastSubmittedPayload,
        liveJsonController: _liveJsonController,
        customPlaygroundSchema: _customPlaygroundSchema,
        onApplyPlaygroundSchema: _applyLivePlaygroundJson,
        onSubmitPlayground: _showSubmissionDialog,
      ),
    ];

    final destinations = <NavigationDestination>[
      NavigationDestination(
        icon: const Icon(Icons.assignment_outlined),
        selectedIcon: const Icon(Icons.assignment_rounded),
        label: loc.tabEnterprise,
      ),
      NavigationDestination(
        icon: const Icon(Icons.linear_scale_rounded),
        selectedIcon: const Icon(Icons.route_rounded),
        label: loc.tabWizard,
      ),
      NavigationDestination(
        icon: const Icon(Icons.auto_awesome_outlined),
        selectedIcon: const Icon(Icons.auto_awesome_rounded),
        label: loc.tabCustom,
      ),
      NavigationDestination(
        icon: const Icon(Icons.visibility_outlined),
        selectedIcon: const Icon(Icons.visibility_rounded),
        label: loc.tabViewer,
      ),
    ];

    return FormioTheme(
      data: baseTheme,
      child: Scaffold(
        appBar: AppBar(
          title: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(loc.appTitle, maxLines: 1),
          ),
          actions: <Widget>[
            ValueListenableBuilder<int?>(
              valueListenable: _draftFieldCount,
              builder: (badgeContext, fieldCount, _) {
                if (fieldCount == null) {
                  return const SizedBox.shrink();
                }
                final message = loc.draftSavedToast(
                  WesternDigitsNormalizer.normalize(fieldCount.toString()),
                );
                return Tooltip(
                  message: message,
                  triggerMode: TooltipTriggerMode.tap,
                  child: Semantics(
                    label: message,
                    child: Padding(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: 8,
                      ),
                      child: Icon(
                        Icons.cloud_done_outlined,
                        color: Theme.of(badgeContext).colorScheme.primary,
                      ),
                    ),
                  ),
                );
              },
            ),
            IconButton(
              tooltip: loc.toggleVisualStyleTooltip,
              onPressed: widget.onToggleVisualStyle,
              icon: Icon(
                widget.visualStyle == FormioVisualStyle.cupertino
                    ? Icons.phone_iphone_rounded
                    : Icons.widgets_outlined,
              ),
            ),
            IconButton(
              tooltip: loc.toggleThemeTooltip,
              onPressed: widget.onToggleThemeMode,
              icon: Icon(
                widget.themeMode == ThemeMode.dark
                    ? Icons.light_mode_outlined
                    : Icons.dark_mode_outlined,
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: TextButton.icon(
                onPressed: widget.onToggleLocale,
                icon: const Icon(Icons.translate_rounded, size: 18),
                label: Text(
                  lang.toUpperCase(),
                  textDirection: TextDirection.ltr,
                ),
              ),
            ),
          ],
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 880),
            child: ValueListenableBuilder<int>(
              valueListenable: _tabIndex,
              builder: (stackContext, activeIndex, _) => IndexedStack(
                index: activeIndex,
                children: <Widget>[
                  for (var i = 0; i < tabs.length; i++)
                    _visitedTabs.contains(i)
                        ? tabs[i]
                        : const SizedBox.shrink(),
                ],
              ),
            ),
          ),
        ),
        bottomNavigationBar: ValueListenableBuilder<int>(
          valueListenable: _tabIndex,
          builder: (navContext, activeIndex, _) => NavigationBar(
            selectedIndex: activeIndex,
            onDestinationSelected: _selectTab,
            destinations: destinations,
          ),
        ),
      ),
    );
  }
}

class _StudioInfoBanner extends StatelessWidget {
  const _StudioInfoBanner({required this.message, required this.icon});

  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 4),
      padding: const EdgeInsetsDirectional.all(14),
      decoration: BoxDecoration(
        color: scheme.primaryContainer.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: scheme.primary.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, color: scheme.primary, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: scheme.onSurface, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

class _EnterpriseStudioTab extends StatelessWidget {
  const _EnterpriseStudioTab({
    required this.loc,
    required this.isReadOnly,
    required this.onReadOnlyChanged,
    required this.controller,
    required this.schema,
    required this.adapters,
    required this.decimalMode,
    required this.useFormioEnvelope,
    required this.includeNulls,
    required this.onCycleDecimalMode,
    required this.onToggleEnvelope,
    required this.onToggleIncludeNulls,
    required this.onSimulate422,
    required this.onValidationFailed,
    required this.onSubmit,
  });

  final ExampleLocalizations loc;
  final bool isReadOnly;
  final ValueChanged<bool> onReadOnlyChanged;
  final FormioController controller;
  final FormioSchema schema;
  final DemoEnvironmentAdapters adapters;
  final FormioDecimalSerialization decimalMode;
  final bool useFormioEnvelope;
  final bool includeNulls;
  final VoidCallback onCycleDecimalMode;
  final ValueChanged<bool> onToggleEnvelope;
  final ValueChanged<bool> onToggleIncludeNulls;
  final VoidCallback onSimulate422;
  final ValueChanged<List<String>> onValidationFailed;
  final FormioSubmitCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final decimalLabel = switch (decimalMode) {
      FormioDecimalSerialization.exactString => loc.decimalExactString,
      FormioDecimalSerialization.numbersOnly => loc.decimalNumbersOnly,
      FormioDecimalSerialization.jsonNumber => loc.decimalJsonNumber,
    };

    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: <Widget>[
        SliverToBoxAdapter(
          child: _StudioInfoBanner(
            message: loc.enterpriseBanner,
            icon: Icons.bolt_rounded,
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 6, 16, 4),
            child: SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: <ButtonSegment<bool>>[
                ButtonSegment<bool>(
                  value: false,
                  icon: const Icon(Icons.edit_note_rounded, size: 18),
                  label: Text(loc.modeEditable),
                ),
                ButtonSegment<bool>(
                  value: true,
                  icon: const Icon(Icons.lock_outline_rounded, size: 18),
                  label: Text(loc.modeReadOnly),
                ),
              ],
              selected: <bool>{isReadOnly},
              onSelectionChanged: (s) => onReadOnlyChanged(s.first),
            ),
          ),
        ),
        if (!isReadOnly)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 16, 2),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  ChoiceChip(
                    label: Text(decimalLabel),
                    selected:
                        decimalMode != FormioDecimalSerialization.exactString,
                    onSelected: (_) => onCycleDecimalMode(),
                  ),
                  ChoiceChip(
                    label: Text(
                      useFormioEnvelope
                          ? loc.envelopeFormioServer
                          : loc.envelopeRawData,
                    ),
                    selected: useFormioEnvelope,
                    onSelected: onToggleEnvelope,
                  ),
                  FilterChip(
                    label: Text(loc.patchIncludeNulls),
                    selected: includeNulls,
                    onSelected: onToggleIncludeNulls,
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.cloud_off_rounded, size: 16),
                    label: Text(loc.simulate422Chip),
                    onPressed: onSimulate422,
                  ),
                ],
              ),
            ),
          ),
        if (isReadOnly)
          FormioForm.sliver(
            key: const ValueKey<String>('enterprise_readonly'),
            schema: schema,
            readOnly: true,
            initialData: DemoSchemas.sampleSubmissionData,
            timezone: FormioTimezone.asiaRiyadh,
            networkAdapter: adapters,
            fileAdapter: adapters,
          )
        else
          FormioForm.sliver(
            key: const ValueKey<String>('enterprise_editable'),
            controller: controller,
            fileAdapter: adapters,
            onValidationFailed: onValidationFailed,
            onSubmit: onSubmit,
          ),
      ],
    );
  }
}

class _WizardStudioTab extends StatelessWidget {
  const _WizardStudioTab({
    required this.bannerText,
    required this.schema,
    required this.onValidationFailed,
    required this.onSubmit,
  });

  final String bannerText;
  final FormioSchema schema;
  final ValueChanged<List<String>> onValidationFailed;
  final FormioSubmitCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        _StudioInfoBanner(
          message: bannerText,
          icon: Icons.account_tree_outlined,
        ),
        Expanded(
          child: FormioForm(
            schema: schema,
            timezone: FormioTimezone.asiaRiyadh,
            onValidationFailed: onValidationFailed,
            onSubmit: onSubmit,
          ),
        ),
      ],
    );
  }
}

class _CustomDesignStudioTab extends StatelessWidget {
  const _CustomDesignStudioTab({
    required this.loc,
    required this.baseTheme,
    required this.schema,
    required this.adapters,
    required this.selectMode,
    required this.gridMode,
    required this.fileMode,
    required this.useGradientPreset,
    required this.onSelectModeChanged,
    required this.onGridModeChanged,
    required this.onFileModeChanged,
    required this.onGradientPresetChanged,
    required this.onValidationFailed,
    required this.onSubmit,
  });

  final ExampleLocalizations loc;
  final FormioThemeData baseTheme;
  final FormioSchema schema;
  final DemoEnvironmentAdapters adapters;
  final FormioSelectPresentation selectMode;
  final FormioDataGridPresentation gridMode;
  final FormioFilePresentation fileMode;
  final bool useGradientPreset;
  final ValueChanged<FormioSelectPresentation> onSelectModeChanged;
  final ValueChanged<FormioDataGridPresentation> onGridModeChanged;
  final ValueChanged<FormioFilePresentation> onFileModeChanged;
  final ValueChanged<bool> onGradientPresetChanged;
  final ValueChanged<List<String>> onValidationFailed;
  final FormioSubmitCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final customizedTheme = baseTheme.copyWith(
      selectPresentation: selectMode,
      dataGridPresentation: gridMode,
      filePresentation: fileMode,
      primaryColor: useGradientPreset ? const Color(0xFF0284C7) : null,
      panelHeaderGradient: useGradientPreset
          ? LinearGradient(
              colors: isDark
                  ? const <Color>[Color(0xFF0F2942), Color(0xFF0B1F33)]
                  : const <Color>[Color(0xFFEEF5FB), Color(0xFFE0EFFA)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            )
          : null,
      panelHeaderAccentBorder: useGradientPreset
          ? const BorderDirectional(
              start: BorderSide(color: Color(0xFF0284C7), width: 4),
            )
          : null,
      primaryButtonGradient: useGradientPreset
          ? const LinearGradient(
              colors: <Color>[Color(0xFF0284C7), Color(0xFF0369A1)],
            )
          : null,
    );

    final customRegistry = FormioComponentRegistry.defaults
        .withKeyBuilder(
          'satisfactionRating',
          (ctx) => StarRatingField(contextData: ctx),
        )
        .withKeyBuilder('priorityLevel', (ctx) {
          final current = ctx.fieldState.value?.toString() ?? 'standard';
          return FormioFieldChrome(
            component: ctx.component,
            errorText: ctx.fieldState.errorText,
            child: SegmentedButton<String>(
              segments: ctx.component.options
                  .map(
                    (o) => ButtonSegment<String>(
                      value: o.value.toString(),
                      label: Text(o.label),
                    ),
                  )
                  .toList(growable: false),
              selected: <String>{current},
              onSelectionChanged: ctx.isReadOnly
                  ? null
                  : (selection) => ctx.onChanged(selection.first),
            ),
          );
        });

    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsetsDirectional.only(bottom: 24),
      children: <Widget>[
        _StudioInfoBanner(
          message: loc.customBanner,
          icon: Icons.palette_outlined,
        ),
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 4),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              ChoiceChip(
                label: Text(
                  selectMode == FormioSelectPresentation.anchored
                      ? loc.styleSelectAnchored
                      : loc.styleSelectSheet,
                ),
                selected: selectMode == FormioSelectPresentation.bottomSheet,
                onSelected: (_) => onSelectModeChanged(
                  selectMode == FormioSelectPresentation.anchored
                      ? FormioSelectPresentation.bottomSheet
                      : FormioSelectPresentation.anchored,
                ),
              ),
              ChoiceChip(
                label: Text(
                  gridMode == FormioDataGridPresentation.cards
                      ? loc.styleGridCards
                      : loc.styleGridTable,
                ),
                selected: gridMode == FormioDataGridPresentation.cards,
                onSelected: (_) => onGridModeChanged(
                  gridMode == FormioDataGridPresentation.cards
                      ? FormioDataGridPresentation.table
                      : FormioDataGridPresentation.cards,
                ),
              ),
              ChoiceChip(
                label: Text(
                  fileMode == FormioFilePresentation.dropzone
                      ? loc.styleFileDropzone
                      : loc.styleFileButton,
                ),
                selected: fileMode == FormioFilePresentation.button,
                onSelected: (_) => onFileModeChanged(
                  fileMode == FormioFilePresentation.dropzone
                      ? FormioFilePresentation.button
                      : FormioFilePresentation.dropzone,
                ),
              ),
              ChoiceChip(
                label: Text(
                  useGradientPreset
                      ? loc.stylePresetGradient
                      : loc.stylePresetDefault,
                ),
                selected: useGradientPreset,
                onSelected: onGradientPresetChanged,
              ),
            ],
          ),
        ),
        FormioForm(
          schema: schema,
          theme: customizedTheme,
          registry: customRegistry,
          fileAdapter: adapters,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          onValidationFailed: onValidationFailed,
          onSubmit: onSubmit,
        ),
      ],
    );
  }
}

class _ViewerPlaygroundStudioTab extends StatelessWidget {
  const _ViewerPlaygroundStudioTab({
    required this.loc,
    required this.lang,
    required this.viewerUsesSchema,
    required this.onViewerModeChanged,
    required this.lastSubmittedPayload,
    required this.liveJsonController,
    required this.customPlaygroundSchema,
    required this.onApplyPlaygroundSchema,
    required this.onSubmitPlayground,
  });

  final ExampleLocalizations loc;
  final String lang;
  final bool viewerUsesSchema;
  final ValueChanged<bool> onViewerModeChanged;
  final Map<String, Object?> lastSubmittedPayload;
  final TextEditingController liveJsonController;
  final FormioSchema? customPlaygroundSchema;
  final VoidCallback onApplyPlaygroundSchema;
  final ValueChanged<Map<String, Object?>> onSubmitPlayground;

  @override
  Widget build(BuildContext context) {
    final enterpriseSchema = DemoSchemas.enterpriseSchema(lang);
    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsetsDirectional.only(bottom: 24),
      children: <Widget>[
        _StudioInfoBanner(message: loc.viewerBanner, icon: Icons.speed_rounded),
        Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: 16,
            vertical: 8,
          ),
          child: SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: <ButtonSegment<bool>>[
              ButtonSegment<bool>(
                value: true,
                icon: const Icon(Icons.schema_outlined),
                label: Text(loc.showWithSchema),
              ),
              ButtonSegment<bool>(
                value: false,
                icon: const Icon(Icons.flash_on_rounded),
                label: Text(loc.showRawFallback),
              ),
            ],
            selected: <bool>{viewerUsesSchema},
            onSelectionChanged: (s) => onViewerModeChanged(s.first),
          ),
        ),
        FormioSubmissionViewer(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: 16,
            vertical: 8,
          ),
          data: lastSubmittedPayload,
          schema: viewerUsesSchema ? enterpriseSchema : null,
          showCurrencyInWords: true,
          optionOverrides: <String, List<FormioSelectOption>>{
            'department': DemoSchemas.departmentOptions(lang),
            'team': DemoSchemas.teamOptionsForDepartment('', lang),
          },
          timezone: FormioTimezone.asiaRiyadh,
        ),
        const Padding(
          padding: EdgeInsetsDirectional.symmetric(
            horizontal: 16,
            vertical: 12,
          ),
          child: Divider(),
        ),
        Padding(
          padding: const EdgeInsetsDirectional.symmetric(horizontal: 16),
          child: Text(
            loc.editLiveSchema,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        Padding(
          padding: const EdgeInsetsDirectional.all(16),
          child: TextField(
            controller: liveJsonController,
            textDirection: TextDirection.ltr,
            maxLines: 10,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5),
            decoration: InputDecoration(
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsetsDirectional.symmetric(horizontal: 16),
          child: FilledButton.icon(
            onPressed: onApplyPlaygroundSchema,
            icon: const Icon(Icons.play_arrow_rounded),
            label: Text(loc.applySchemaButton),
          ),
        ),
        if (customPlaygroundSchema != null)
          FormioForm(
            key: ValueKey<int>(customPlaygroundSchema.hashCode),
            schema: customPlaygroundSchema,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            showDefaultSubmitButton: true,
            onSubmit: onSubmitPlayground,
          ),
      ],
    );
  }
}
